import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppFlavor { dev, staging, prod }

/// Build-time configuration. The flavor comes from `flutter run --flavor <name>`; the API URL can
/// be overridden with `--dart-define=API_BASE_URL=...`.
class AppConfig {
  const AppConfig({required this.flavor, required this.apiBaseUrl});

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
    );
  }

  final AppFlavor flavor;
  final String apiBaseUrl;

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
