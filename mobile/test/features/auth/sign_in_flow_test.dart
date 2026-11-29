import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/features/auth/presentation/code_screen.dart';
import 'package:home_ledger/features/auth/presentation/sign_in_screen.dart';
import 'package:home_ledger/features/home/presentation/home_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/test_app.dart';
import 'auth_repository_test.dart' show FakeGoogle;

const _email = 'ayesha@example.com';

/// The page's list (text fields have their own Scrollable inside).
final _page = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;

FakeApi happyApi() => FakeApi()
  ..on('POST /v1/auth/otp/request', (_) => const FakeResponse(202, {'status': 'accepted'}))
  ..on('POST /v1/auth/otp/verify', (r) {
    return r.json!['code'] == '123456'
        ? FakeResponse(200, ApiFixtures.authResponse())
        : FakeResponse(401, ApiFixtures.error('invalid_code'));
  })
  ..on('POST /v1/auth/logout', (_) => const FakeResponse(204));

Future<void> enterEmailAndSend(WidgetTester tester, [String email = _email]) async {
  await tester.enterText(find.byType(TextField), email);
  await tester.tap(find.text('Send code'));
  await settle(tester);
}

Future<void> enterCode(WidgetTester tester, String code) async {
  await tester.enterText(find.byType(TextField), code);
  await settle(tester);
}

Future<void> checkGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void main() {
  group('signed out', () {
    testWidgets('opens on Sign in; no Google button when the build has no Google id', (
      tester,
    ) async {
      await pumpApp(tester, savedLocale: 'en');
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.text('Continue with Google'), findsNothing);
    });

    testWidgets('email → code → Home: signs in and stores the session', (tester) async {
      final api = happyApi();
      final db = await pumpApp(tester, savedLocale: 'en', api: api);

      await enterEmailAndSend(tester);
      expect(find.byType(CodeScreen), findsOneWidget);
      expect(find.textContaining(_email), findsOneWidget);

      await enterCode(tester, '123456'); // signs in on the 6th digit, no extra tap

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(api.sent('POST /v1/auth/otp/verify').single.json!['email'], _email);
      expect((await db.settingsDao.get()).currentProfileId, ApiFixtures.profileId);
      expect(await const FlutterSecureStorage().read(key: 'auth.refresh_token'), 'refresh-1');
    });

    testWidgets('an invalid email is caught on the phone (no request)', (tester) async {
      final api = happyApi();
      await pumpApp(tester, savedLocale: 'en', api: api);

      await enterEmailAndSend(tester, 'ayesha@');

      expect(find.text('Enter an email address like name@example.com.'), findsOneWidget);
      expect(api.requests, isEmpty);
    });

    testWidgets('offline: says the server cannot be reached and stays on Sign in', (tester) async {
      await pumpApp(tester, savedLocale: 'en', api: FakeApi()..offline = true);

      await enterEmailAndSend(tester);

      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.textContaining("Can't reach Home Ledger"), findsOneWidget);
    });

    testWidgets('a wrong code shows why, clears the field, and keeps you on the code screen', (
      tester,
    ) async {
      await pumpApp(tester, savedLocale: 'en', api: happyApi());
      await enterEmailAndSend(tester);

      await enterCode(tester, '000000');

      expect(find.byType(CodeScreen), findsOneWidget);
      expect(find.textContaining('That code is wrong or has expired'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    });

    testWidgets('Urdu digits typed on an Urdu keyboard work', (tester) async {
      final api = happyApi();
      await pumpApp(tester, savedLocale: 'ur', api: api);
      await tester.enterText(find.byType(TextField), _email);
      await tester.tap(find.byType(FilledButton)); // "کوڈ بھیجیں"
      await settle(tester);

      await enterCode(tester, '۱۲۳۴۵۶');

      expect(api.sent('POST /v1/auth/otp/verify').single.json!['code'], '123456');
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('resend waits 60 s, then sends a new code', (tester) async {
      final api = happyApi();
      await pumpApp(tester, savedLocale: 'en', api: api);
      await enterEmailAndSend(tester);

      expect(find.text('Send a new code in 60 s'), findsOneWidget);
      final waiting = tester.widget<TextButton>(
        find.ancestor(of: find.text('Send a new code in 60 s'), matching: find.byType(TextButton)),
      );
      expect(waiting.onPressed, isNull);

      await tester.pump(CodeScreen.resendAfter);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send a new code'));
      await settle(tester);

      expect(api.sent('POST /v1/auth/otp/request'), hasLength(2));
      expect(find.text('New code sent. Check your email.'), findsOneWidget);
    });

    testWidgets('"Use a different email" goes back to Sign in', (tester) async {
      await pumpApp(tester, savedLocale: 'en', api: happyApi());
      await enterEmailAndSend(tester);

      await tester.tap(find.text('Use a different email'));
      await settle(tester);

      expect(find.byType(SignInScreen), findsOneWidget);
    });

    testWidgets('Continue with Google signs in when the build has Google', (tester) async {
      final api = FakeApi()
        ..on('POST /v1/auth/google', (_) => FakeResponse(200, ApiFixtures.authResponse()));
      await pumpApp(tester, savedLocale: 'en', api: api, google: FakeGoogle('id-token'));

      await tester.tap(find.text('Continue with Google'));
      await settle(tester);

      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('signed in', () {
    testWidgets('opens Home offline with no network calls', (tester) async {
      final api = FakeApi()..offline = true;
      await pumpApp(tester, savedLocale: 'en', signedIn: true, api: api);

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(api.requests, isEmpty);
    });

    testWidgets('Sign out (confirmed) revokes the session and returns to Sign in', (tester) async {
      final api = happyApi();
      final db = await pumpApp(tester, savedLocale: 'en', signedIn: true, api: api);

      await tester.tap(find.byTooltip('More options'));
      await settle(tester);
      await tester.tap(find.text('Sign out'));
      await settle(tester);
      expect(find.text('Sign out of Home Ledger?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
      await settle(tester);

      expect(find.byType(SignInScreen), findsOneWidget);
      expect(api.sent('POST /v1/auth/logout').single.authorization, 'Bearer access-0');
      expect((await db.settingsDao.get()).currentProfileId, isNull);
      expect(await const FlutterSecureStorage().read(key: 'auth.refresh_token'), isNull);
    });

    testWidgets('"Stay signed in" keeps you on Home', (tester) async {
      final api = happyApi();
      await pumpApp(tester, savedLocale: 'en', signedIn: true, api: api);

      await tester.tap(find.byTooltip('More options'));
      await settle(tester);
      await tester.tap(find.text('Sign out'));
      await settle(tester);
      await tester.tap(find.text('Stay signed in'));
      await settle(tester);

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(api.requests, isEmpty);
    });
  });

  group('layout and accessibility', () {
    testWidgets('Sign in in Urdu is right to left; the email field stays left to right', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester, savedLocale: 'ur', google: FakeGoogle('t'));

      final title = find.text('ہوم لیجر میں سائن اِن کریں');
      expect(Directionality.of(tester.element(title)), TextDirection.rtl);
      expect(tester.widget<TextField>(find.byType(TextField)).textDirection, TextDirection.ltr);
      await checkGuidelines(tester);
      handle.dispose();
    });

    testWidgets('Sign in (English, with Google) meets guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester, savedLocale: 'en', google: FakeGoogle('t'));
      await checkGuidelines(tester);
      handle.dispose();
    });

    for (final locale in ['en', 'ur']) {
      testWidgets('code screen ($locale) meets guidelines', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpApp(tester, savedLocale: locale, api: happyApi());
        await tester.enterText(find.byType(TextField), _email);
        await tester.tap(find.byType(FilledButton));
        await settle(tester);
        expect(find.byType(CodeScreen), findsOneWidget);
        await checkGuidelines(tester);
        handle.dispose();
      });

      testWidgets('sign-in screens ($locale) work at 200% text without overflow', (tester) async {
        // A typical phone (412 x 915 dp) with the largest common text setting.
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.625;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, savedLocale: locale, api: happyApi(), google: FakeGoogle('t'));
        expect(tester.takeException(), isNull);

        await tester.scrollUntilVisible(find.byType(TextField), 100, scrollable: _page);
        await tester.enterText(find.byType(TextField), _email);
        await tester.scrollUntilVisible(find.byType(FilledButton), 100, scrollable: _page);
        await tester.tap(find.byType(FilledButton));
        await settle(tester);
        expect(find.byType(CodeScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
