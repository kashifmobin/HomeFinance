import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:home_ledger_api/home_ledger_api.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app/config/app_config.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/data/google_id_token_source.dart';
import '../../features/auth/data/token_store.dart';
import '../db/db_providers.dart';
import 'auth_interceptor.dart';
import 'token_refresher.dart';

/// Platform secure storage (Keystore / Keychain). Tests use `FlutterSecureStorage.setMockInitialValues`.
final secureStorageProvider = Provider<FlutterSecureStorage>((ref) => const FlutterSecureStorage());

final tokenStoreProvider = Provider<TokenStore>(
  (ref) => TokenStore(ref.watch(secureStorageProvider)),
);

BaseOptions _options(AppConfig config) => BaseOptions(
  baseUrl: config.apiBaseUrl,
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 20),
);

/// Dio for public endpoints (sign-in, refresh). No auth interceptor. Tests override it.
final publicDioProvider = Provider<Dio>((ref) {
  final dio = Dio(_options(ref.watch(appConfigProvider)));
  ref.onDispose(dio.close);
  return dio;
});

/// Rotates tokens; ends the local session when the server rejects the refresh token.
final tokenRefresherProvider = Provider<TokenRefresher>((ref) {
  final settings = ref.watch(settingsDaoProvider);
  return TokenRefresher(
    store: ref.watch(tokenStoreProvider),
    api: AuthApi(ref.watch(publicDioProvider)),
    // The refresher already cleared the tokens; signing out locally sends the router to Sign in.
    onSessionEnded: () => settings.setCurrentProfile(null),
  );
});

/// Dio for everything else: adds the access token and refreshes it as needed.
final apiDioProvider = Provider<Dio>((ref) {
  final public = ref.watch(publicDioProvider);
  final dio = Dio(public.options.copyWith());
  dio.httpClientAdapter = public.httpClientAdapter; // same transport (tests swap it)
  dio.interceptors.add(
    AuthInterceptor(
      store: ref.watch(tokenStoreProvider),
      refresher: ref.watch(tokenRefresherProvider),
      dio: () => dio,
    ),
  );
  return dio;
});

/// Google sign-in, or null when the build has no Google client id.
final googleIdTokenSourceProvider = Provider<GoogleIdTokenSource?>((ref) {
  final config = ref.watch(appConfigProvider);
  return config.hasGoogleSignIn ? PluginGoogleIdTokenSource(config.googleServerClientId) : null;
});

/// What the API records about this install at sign-in.
final deviceInfoProvider = Provider<Future<Device> Function()>((ref) {
  final settings = ref.watch(settingsDaoProvider);
  return () async => Device(
    deviceId: await settings.installId(),
    platform: defaultTargetPlatform == TargetPlatform.iOS
        ? DevicePlatformEnum.ios
        : DevicePlatformEnum.android,
    appVersion: (await PackageInfo.fromPlatform()).version,
  );
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    publicApi: AuthApi(ref.watch(publicDioProvider)),
    securedApi: AuthApi(ref.watch(apiDioProvider)),
    tokens: ref.watch(tokenStoreProvider),
    settings: ref.watch(settingsDaoProvider),
    profiles: ref.watch(profilesDaoProvider),
    device: ref.watch(deviceInfoProvider),
    google: ref.watch(googleIdTokenSourceProvider),
  ),
);
