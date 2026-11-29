import 'package:dio/dio.dart';
import 'package:home_ledger_api/home_ledger_api.dart';

import '../../features/auth/data/token_store.dart';
import '../../features/auth/domain/auth_tokens.dart';

/// Rotates the refresh token. Only one refresh runs at a time (the API treats a reused refresh
/// token as theft and revokes the session); callers that arrive meanwhile share its result.
class TokenRefresher {
  TokenRefresher({
    required TokenStore store,
    required AuthApi api,
    required Future<void> Function() onSessionEnded,
  }) : _store = store,
       _api = api,
       _onSessionEnded = onSessionEnded;

  final TokenStore _store;

  /// Must use a Dio without the auth interceptor.
  final AuthApi _api;
  final Future<void> Function() _onSessionEnded;

  Future<AuthTokens>? _inFlight;

  /// Returns fresh tokens. If [rejectedAccessToken] is given and the stored access token is
  /// already a different one (another call refreshed first), that one is returned with no call.
  ///
  /// Throws [SessionEndedException] when there is no session or the server rejects the refresh
  /// token (tokens are then cleared). Network errors are rethrown and the tokens kept.
  Future<AuthTokens> refresh({String? rejectedAccessToken}) {
    final running = _inFlight;
    if (running != null) return running;
    final next = _refresh(rejectedAccessToken);
    _inFlight = next;
    // Free the slot either way; the error still reaches every caller through [next].
    next.then<void>((_) => _inFlight = null, onError: (Object _) => _inFlight = null);
    return next;
  }

  Future<AuthTokens> _refresh(String? rejectedAccessToken) async {
    final current = await _store.read();
    if (current == null) {
      await _onSessionEnded();
      throw const SessionEndedException();
    }
    if (rejectedAccessToken != null && current.accessToken != rejectedAccessToken) return current;

    try {
      final response = await _api.refreshTokens(
        refreshRequest: RefreshRequest(refreshToken: current.refreshToken),
      );
      final pair = response.data!;
      final tokens = AuthTokens(
        accessToken: pair.accessToken,
        accessTokenExpiresAt: pair.accessTokenExpiresAt,
        refreshToken: pair.refreshToken,
        refreshTokenExpiresAt: pair.refreshTokenExpiresAt,
      );
      await _store.save(tokens);
      return tokens;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 400) {
        await _store.clear();
        await _onSessionEnded();
        throw const SessionEndedException();
      }
      rethrow;
    }
  }
}
