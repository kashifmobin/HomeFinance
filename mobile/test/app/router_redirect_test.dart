import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/app/router.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/app_settings.dart';

AppSettingsRow row({String? locale, String? profile, DateTime? onboarded}) => AppSettingsRow(
  id: 1,
  installId: 'install',
  locale: locale,
  themeMode: AppThemeMode.system,
  onboardingCompletedAt: onboarded,
  currentProfileId: profile,
);

void main() {
  test('no settings yet: stay put (the app shows a blank background meanwhile)', () {
    expect(redirectFor(null, AppRoutes.home), isNull);
  });

  group('first launch (no language chosen)', () {
    test('always goes to the language screen', () {
      for (final at in [AppRoutes.home, AppRoutes.signIn, AppRoutes.language]) {
        expect(redirectFor(row(), at), AppRoutes.welcome, reason: at);
      }
      expect(redirectFor(row(), AppRoutes.welcome), isNull);
    });
  });

  group('signed out', () {
    final r = row(locale: 'ur');

    test('goes to Sign in from Home and from the finished language screen', () {
      expect(redirectFor(r, AppRoutes.home), AppRoutes.signIn);
      expect(redirectFor(r, AppRoutes.welcome), AppRoutes.signIn);
    });

    test('may stay on Sign in, the code screen, and the language screen', () {
      expect(redirectFor(r, AppRoutes.signIn), isNull);
      expect(redirectFor(r, AppRoutes.signInCode), isNull);
      expect(redirectFor(r, AppRoutes.language), isNull);
    });
  });

  group('signed in', () {
    final r = row(locale: 'en', profile: 'p-1');

    test('never sees the sign-in or welcome screens', () {
      expect(redirectFor(r, AppRoutes.signIn), AppRoutes.home);
      expect(redirectFor(r, AppRoutes.signInCode), AppRoutes.home);
      expect(redirectFor(r, AppRoutes.welcome), AppRoutes.home);
    });

    test('stays on Home and Language', () {
      expect(redirectFor(r, AppRoutes.home), isNull);
      expect(redirectFor(r, AppRoutes.language), isNull);
    });
  });
}
