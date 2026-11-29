import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppFlavor { dev, staging, prod }

/// Build-time configuration. The flavor comes from `flutter run --flavor <name>`; the API URL can
/// be overridden with `--dart-define=API_BASE_URL=...`. Google sign-in is shown only when built
/// with `--dart-define=GOOGLE_SERVER_CLIENT_ID=<web OAuth client id>` (see setup/SETUP.md).
class AppConfig {
  const AppConfig({required this.flavor, required this.apiBaseUrl, this.googleServerClientId = ''});

  factory AppConfig.fromEnvironment() {
    final flavor = switch (appFlavor) {
      'prod' => AppFlavor.prod,
      'staging' => AppFlavor.staging,
      _ => AppFlavor.dev,
    };
    const override = String.fromEnvironment('API_BASE_URL');
    return AppConfig(
      flavor: flavor,
      apiBaseUrl: override.isNotEmpty ? override : _defaultApiBaseUrl(flavor),
      googleServerClientId: const String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID'),
    );
  }

  final AppFlavor flavor;
  final String apiBaseUrl;

  /// The Google OAuth **web** client id; the API checks ID tokens against it. Empty = no Google.
  final String googleServerClientId;

  bool get hasGoogleSignIn => googleServerClientId.isNotEmpty;

  bool get isDev => flavor == AppFlavor.dev;

  /// Dev talks to the API on this PC. For a phone on USB run `adb reverse tcp:3000 tcp:3000`
  /// first; for the Android emulator pass `--dart-define=API_BASE_URL=http://10.0.2.2:3000`.
  /// Staging and prod hosts are decided when deployment is (deferred).
  static String _defaultApiBaseUrl(AppFlavor flavor) => switch (flavor) {
    AppFlavor.dev => 'http://localhost:3000',
    AppFlavor.staging => 'https://staging-api.invalid',
    AppFlavor.prod => 'https://api.invalid',
  };
}

/// Overridden in main() with the real config; tests override it with a fixture.
final appConfigProvider = Provider<AppConfig>(
  (ref) => throw UnimplementedError('appConfigProvider must be overridden in main()'),
);
