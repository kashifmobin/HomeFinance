import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/features/app_lock/presentation/app_lock_settings_screen.dart';
import 'package:home_ledger/features/app_lock/presentation/lock_screen.dart';
import 'package:home_ledger/features/auth/presentation/sign_in_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_lock_fakes.dart';
import '../../helpers/fake_api.dart';
import '../../helpers/test_app.dart';

const _pin = '2580';
const _homeEmpty = 'No entries yet';

Future<Map<String, String>> _locked(WidgetTester tester, {bool biometric = false}) async =>
    (await tester.runAsync(() => lockedStorage(_pin, biometric: biometric)))!;

Future<void> _typePin(WidgetTester tester, String pin, {String button = 'Unlock'}) async {
  await tester.enterText(find.byType(TextField), pin);
  await tester.tap(find.text(button));
  await settle(tester);
}

Future<void> _openAppLockSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('More options'));
  await settle(tester);
  await tester.tap(find.text('App lock'));
  await settle(tester);
}

/// Sends the app to the background and back, [away] apart on [clock].
Future<void> _background(WidgetTester tester, TestClock clock, Duration away) async {
  for (final s in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  clock.advance(away);
  for (final s in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await settle(tester);
}

void main() {
  group('turning it on', () {
    testWidgets('from Home: PIN twice, then it is on', (tester) async {
      await pumpApp(tester, savedLocale: 'en', signedIn: true);
      await _openAppLockSettings(tester);
      expect(find.byType(AppLockSettingsScreen), findsOneWidget);

      await tester.tap(find.text('Set a PIN'));
      await settle(tester);
      await _typePin(tester, _pin, button: 'Next');
      expect(find.text('Enter the PIN again'), findsOneWidget);
      await _typePin(tester, _pin, button: 'Turn on app lock');

      expect(find.text('App lock is on'), findsOneWidget);
      expect(find.text('App lock is on.'), findsOneWidget); // snackbar
      expect(find.byType(LockScreen), findsNothing); // stays unlocked
      expect(
        await const FlutterSecureStorage().read(key: 'app_lock.pin_hash'),
        isNot(contains(_pin)),
      );
    });

    testWidgets('a short PIN and a mismatch are explained', (tester) async {
      await pumpApp(tester, savedLocale: 'en', signedIn: true);
      await _openAppLockSettings(tester);
      await tester.tap(find.text('Set a PIN'));
      await settle(tester);

      await _typePin(tester, '12', button: 'Next');
      expect(find.text('Use 4 to 6 digits.'), findsOneWidget);

      await _typePin(tester, _pin, button: 'Next');
      await _typePin(tester, '1111', button: 'Turn on app lock');
      expect(find.text("The PINs don't match. Enter your new PIN again."), findsOneWidget);
      expect(find.text('New PIN (4 to 6 digits)'), findsOneWidget);
      expect(await const FlutterSecureStorage().read(key: 'app_lock.pin_hash'), isNull);
    });
  });

  group('lock screen', () {
    testWidgets('covers Home on start; the right PIN opens it', (tester) async {
      await pumpApp(tester, savedLocale: 'en', signedIn: true, secure: await _locked(tester));

      expect(find.byType(LockScreen), findsOneWidget);
      expect(find.text('Enter your PIN'), findsOneWidget);
      expect(find.text(_homeEmpty), findsNothing); // offstage: not shown or read out

      await _typePin(tester, _pin);
      expect(find.byType(LockScreen), findsNothing);
      expect(find.text(_homeEmpty), findsOneWidget);
    });

    testWidgets('wrong PINs count down, then entry pauses for 30 s', (tester) async {
      final clock = TestClock();
      await pumpApp(
        tester,
        savedLocale: 'en',
        signedIn: true,
        secure: await _locked(tester),
        clock: clock.call,
      );

      await _typePin(tester, '1111');
      expect(find.text('Wrong PIN. 4 tries left before a short wait.'), findsOneWidget);
      // The field keeps focus (and the keyboard) for the next try.
      expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
      for (var i = 0; i < 3; i++) {
        await _typePin(tester, '1111');
      }
      expect(find.text('Wrong PIN. 1 try left before a short wait.'), findsOneWidget);

      await _typePin(tester, '1111');
      expect(find.text('Too many wrong tries. Try again in 30 s.'), findsOneWidget);
      final unlock = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Unlock'));
      expect(unlock.onPressed, isNull);

      clock.advance(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      await _typePin(tester, _pin);
      expect(find.text(_homeEmpty), findsOneWidget);
    });

    testWidgets('Forgot PIN signs out and removes the lock', (tester) async {
      final api = FakeApi()..on('POST /v1/auth/logout', (_) => const FakeResponse(204));
      final db = await pumpApp(
        tester,
        savedLocale: 'en',
        signedIn: true,
        api: api,
        secure: await _locked(tester),
      );

      await tester.tap(find.text('Forgot PIN?'));
      await settle(tester);
      expect(find.text('Sign out to reset your PIN?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
      await settle(tester);

      expect(find.byType(LockScreen), findsNothing);
      expect(find.byType(SignInScreen), findsOneWidget);
      expect((await db.settingsDao.get()).currentProfileId, isNull);
      expect(await const FlutterSecureStorage().read(key: 'app_lock.pin_hash'), isNull);
    });

    testWidgets('offers fingerprint / face straight away when turned on', (tester) async {
      final biometric = FakeBiometric();
      await pumpApp(
        tester,
        savedLocale: 'en',
        signedIn: true,
        secure: await _locked(tester, biometric: true),
        biometric: biometric,
      );

      expect(biometric.prompts, 1);
      expect(find.byType(LockScreen), findsNothing);
      expect(find.text(_homeEmpty), findsOneWidget);
    });

    testWidgets('a cancelled scan leaves the PIN and a retry button', (tester) async {
      final biometric = FakeBiometric(succeeds: false);
      await pumpApp(
        tester,
        savedLocale: 'en',
        signedIn: true,
        secure: await _locked(tester, biometric: true),
        biometric: biometric,
      );

      expect(find.byType(LockScreen), findsOneWidget);
      biometric.succeeds = true;
      await tester.tap(find.text('Use fingerprint'));
      await settle(tester);
      expect(biometric.prompts, 2);
      expect(find.text(_homeEmpty), findsOneWidget);
    });

    testWidgets('locks again after 60 s in the background, not after 30 s', (tester) async {
      final clock = TestClock();
      await pumpApp(
        tester,
        savedLocale: 'en',
        signedIn: true,
        secure: await _locked(tester),
        clock: clock.call,
      );
      await _typePin(tester, _pin);

      await _background(tester, clock, const Duration(seconds: 30));
      expect(find.byType(LockScreen), findsNothing);

      await _background(tester, clock, const Duration(seconds: 61));
      expect(find.byType(LockScreen), findsOneWidget);
    });

    testWidgets('Urdu: right to left, Urdu font, Urdu digits accepted', (tester) async {
      await pumpApp(tester, savedLocale: 'ur', signedIn: true, secure: await _locked(tester));

      const title = 'اپنا پن درج کریں';
      expect(find.text(title), findsOneWidget);
      expect(Directionality.of(tester.element(find.text(title))), TextDirection.rtl);
      expect(
        Theme.of(tester.element(find.text(title))).textTheme.titleLarge?.fontFamily,
        'NotoNaskhArabic',
      );

      await _typePin(tester, '۲۵۸۰', button: 'کھولیں');
      expect(find.byType(LockScreen), findsNothing);
    });
  });

  group('turning it off', () {
    testWidgets('needs the current PIN', (tester) async {
      await pumpApp(tester, savedLocale: 'en', signedIn: true, secure: await _locked(tester));
      await _typePin(tester, _pin);
      await _openAppLockSettings(tester);

      await tester.tap(find.text('Turn off app lock'));
      await settle(tester);
      await _typePin(tester, '1111', button: 'Turn off');
      expect(find.text('That PIN is wrong.'), findsOneWidget);

      await _typePin(tester, _pin, button: 'Turn off');
      expect(find.text('App lock is off.'), findsOneWidget);
      expect(find.text('Set a PIN'), findsOneWidget);
      expect(await const FlutterSecureStorage().read(key: 'app_lock.pin_hash'), isNull);
    });

    testWidgets('fingerprint switch is off and explained when the phone has none', (tester) async {
      await pumpApp(tester, savedLocale: 'en', signedIn: true, secure: await _locked(tester));
      await _typePin(tester, _pin);
      await _openAppLockSettings(tester);

      final tile = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
      expect(tile.onChanged, isNull);
      expect(
        find.text("To use your fingerprint here, set it up in your phone's settings first."),
        findsOneWidget,
      );
    });

    testWidgets('fingerprint switch asks for a scan before turning on', (tester) async {
      final biometric = FakeBiometric();
      await pumpApp(
        tester,
        savedLocale: 'en',
        signedIn: true,
        secure: await _locked(tester),
        biometric: biometric,
      );
      await _typePin(tester, _pin);
      await _openAppLockSettings(tester);

      await tester.tap(find.byType(SwitchListTile));
      await settle(tester);
      expect(biometric.prompts, 1);
      expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isTrue);
    });
  });

  group('accessibility', () {
    for (final locale in ['en', 'ur']) {
      testWidgets('lock screen at 200% text has no overflow ($locale)', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(
          tester,
          savedLocale: locale,
          signedIn: true,
          secure: await _locked(tester, biometric: true),
          biometric: FakeBiometric(succeeds: false),
        );
        expect(find.byType(LockScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('settings at 200% text has no overflow', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, savedLocale: 'ur', signedIn: true, secure: await _locked(tester));
      await _typePin(tester, _pin, button: 'کھولیں');
      await tester.tap(find.byTooltip('مزید اختیارات'));
      await settle(tester);
      await tester.tap(find.text('ایپ لاک'));
      await settle(tester);
      expect(find.byType(AppLockSettingsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('lock screen meets tap-target, labelling and contrast guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        savedLocale: 'en',
        signedIn: true,
        secure: await _locked(tester, biometric: true),
        biometric: FakeBiometric(succeeds: false),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('settings meets tap-target, labelling and contrast guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        savedLocale: 'en',
        signedIn: true,
        secure: await _locked(tester),
        biometric: FakeBiometric(),
      );
      await _typePin(tester, _pin);
      await _openAppLockSettings(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });
}
