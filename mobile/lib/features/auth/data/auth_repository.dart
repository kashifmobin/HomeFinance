import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:home_ledger_api/home_ledger_api.dart' as api;

import '../../../core/api/api_error.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/daos/profiles_dao.dart';
import '../../../core/db/daos/settings_dao.dart';
import '../../../core/db/tables/profiles.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_tokens.dart';
import 'google_id_token_source.dart';
import 'token_store.dart';

/// Signing in and out (AUTH-01). Network calls happen only here, on explicit user actions; once
/// signed in, the app works offline because "signed in" is read from the local database
/// (`app_settings.current_profile_id`), not from the server.
class AuthRepository {
  AuthRepository({
    required this._publicApi,
    required this._securedApi,
    required this._tokens,
    required this._settings,
    required this._profiles,
    required this._device,
    this._google,
  });

  /// No auth interceptor (sign-in endpoints are public).
  final api.AuthApi _publicApi;

  /// With the auth interceptor (logout needs the access token).
  final api.AuthApi _securedApi;
  final TokenStore _tokens;
  final SettingsDao _settings;
  final ProfilesDao _profiles;
  final Future<api.Device> Function() _device;
  final GoogleIdTokenSource? _google;

  bool get hasGoogle => _google != null;

  /// Emails a 6-digit code. The server answers the same way whether or not the account exists.
  Future<void> requestCode(String email) =>
      _call(() => _publicApi.requestOtp(otpRequest: api.OtpRequest(email: email.trim())));

  /// Exchanges the emailed code for a session (creates the account on first use).
  Future<void> verifyCode(String email, String code) async {
    final device = await _device();
    final locale = await _locale();
    final response = await _call(
      () => _publicApi.verifyOtp(
        otpVerifyRequest: api.OtpVerifyRequest(
          email: email.trim(),
          code: code,
          device: device,
          locale: locale,
        ),
      ),
    );
    await _startSession(response.data!);
  }

  /// Opens the Google sheet. Returns false if the person closed it.
  Future<bool> signInWithGoogle() async {
    final google = _google;
    if (google == null) throw const AuthException(AuthFailure.google);
    final String? idToken;
    try {
      idToken = await google.signIn();
    } on Exception {
      throw const AuthException(AuthFailure.google);
    }
    if (idToken == null) return false;
    final device = await _device();
    final locale = await _locale();
    final response = await _call(
      () => _publicApi.signInWithGoogle(
        googleSignInRequest: api.GoogleSignInRequest(
          idToken: idToken!,
          device: device,
          locale: locale,
        ),
      ),
    );
    await _startSession(response.data!);
    return true;
  }

  /// Revokes the session on the server when reachable, then always ends it on this phone.
  /// Local data stays (it belongs to this install until sync and account deletion exist).
  Future<void> signOut() async {
    try {
      await _securedApi.logout();
    } on DioException {
      // Offline or already revoked: the refresh token is deleted below, so it can't be used.
    }
    try {
      await _google?.signOut();
    } on Exception {
      // Not signed in with Google, or the plugin is unavailable.
    }
    await endLocalSession();
  }

  /// Forgets the session on this phone. Also called when the server rejects the refresh token.
  Future<void> endLocalSession() async {
    await _tokens.clear();
    await _settings.setCurrentProfile(null);
  }

  Future<api.Locale?> _locale() async => switch ((await _settings.get()).locale) {
    'ur' => api.Locale.ur,
    'en' => api.Locale.en,
    _ => null,
  };

  Future<void> _startSession(api.AuthResponse r) async {
    await _tokens.save(
      AuthTokens(
        accessToken: r.accessToken,
        accessTokenExpiresAt: r.accessTokenExpiresAt,
        refreshToken: r.refreshToken,
        refreshTokenExpiresAt: r.refreshTokenExpiresAt,
      ),
    );
    final p = r.me.profile;
    await _profiles.upsertFromServer(
      ProfilesCompanion.insert(
        id: p.id,
        userId: Value(r.me.user.id),
        kind: p.kind == api.ProfileKindEnum.managed ? ProfileKind.managed : ProfileKind.user,
        displayName: p.displayName,
        avatar: Value(p.avatar),
        birthDate: Value(p.birthDate),
        currency: Value(p.currency),
        locale: Value(p.locale.value),
        // The API doesn't send created_at for profiles yet; updated_at is the best known value.
        createdAt: p.updatedAt.toUtc(),
        updatedAt: p.updatedAt.toUtc(),
      ),
    );
    await _settings.setCurrentProfile(p.id);
  }

  Future<Response<T>> _call<T>(Future<Response<T>> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw AuthException(_failure(e));
    }
  }

  static AuthFailure _failure(DioException e) {
    if (isNetworkError(e)) return AuthFailure.network;
    if (e.response?.statusCode == 429) return AuthFailure.tooManyRequests;
    return switch (apiErrorCode(e)) {
      'invalid_code' => AuthFailure.invalidCode,
      'account_locked' => AuthFailure.accountLocked,
      'validation_failed' => AuthFailure.invalidEmail,
      'email_unavailable' => AuthFailure.emailUnavailable,
      'invalid_google_token' || 'google_not_configured' => AuthFailure.google,
      _ => AuthFailure.unknown,
    };
  }
}
