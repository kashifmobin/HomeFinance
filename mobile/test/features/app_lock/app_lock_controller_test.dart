import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/db_providers.dart';
import 'package:home_ledger/features/app_lock/domain/app_lock_controller.dart';

import '../../core/db/test_database.dart';
import '../../helpers/app_lock_fakes.dart';

const _pin = '2580';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized(); // AppLifecycleListener needs a binding

  late AppDatabase db;
  late TestClock clock;
  late FakeBiometric biometric;

  setUp(() async {
    db = openTestDatabase();
    await db.settingsDao.setCurrentProfile('profile-1'); // signed in
    clock = TestClock();
    biometric = FakeBiometric();
    FlutterSecureStorage.setMockInitialValues({});
  });

  tearDown(() => db.close());

  /// A fresh container is like a cold start of the app (secure storage and db persist).
  Future<ProviderContainer> start() async {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        pinStoreProvider.overrideWith((ref) => fastPinStore()),
        biometricAuthProvider.overrideWithValue(biometric),
        appLockClockProvider.overrideWithValue(clock.call),
      ],
    );
    addTearDown(container.dispose);
    container.listen(appLockProvider, (_, _) {}); // keep it alive
    while (!container.read(appLockProvider).ready) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    return container;
  }

  Future<ProviderContainer> startWithPin({bool withBiometric = false}) async {
    final first = await start();
    await first.read(appLockProvider.notifier).enable(_pin);
    if (withBiometric) {
      await first.read(appLockProvider.notifier).setBiometric(enabled: true, reason: 'r');
    }
    first.dispose();
    return start();
  }

  AppLockState stateOf(ProviderContainer c) => c.read(appLockProvider);
  AppLockController lockOf(ProviderContainer c) => c.read(appLockProvider.notifier);

  test('no PIN: never locked', () async {
    final c = await start();
    expect(stateOf(c).enabled, isFalse);
    expect(stateOf(c).locked, isFalse);
  });

  test('turning it on keeps the app unlocked; the next cold start is locked', () async {
    final c = await start();
    await lockOf(c).enable(_pin);
    expect(stateOf(c).enabled, isTrue);
    expect(stateOf(c).locked, isFalse);
    c.dispose();

    final restarted = await start();
    expect(stateOf(restarted).locked, isTrue);
  });

  test('the right PIN unlocks', () async {
    final c = await startWithPin();
    expect(await lockOf(c).unlockWithPin(_pin), PinCheck.ok);
    expect(stateOf(c).locked, isFalse);
  });

  group('background', () {
    test('back within 60 s stays unlocked', () async {
      final c = await startWithPin();
      await lockOf(c).unlockWithPin(_pin);
      lockOf(c).onAppHidden();
      clock.advance(const Duration(seconds: 59));
      lockOf(c).onAppShown();
      expect(stateOf(c).locked, isFalse);
    });

    test('back after 60 s or more locks', () async {
      final c = await startWithPin();
      await lockOf(c).unlockWithPin(_pin);
      lockOf(c).onAppHidden();
      clock.advance(const Duration(seconds: 60));
      lockOf(c).onAppShown();
      expect(stateOf(c).locked, isTrue);
    });

    test('does nothing without a PIN', () async {
      final c = await start();
      lockOf(c).onAppHidden();
      clock.advance(const Duration(minutes: 10));
      lockOf(c).onAppShown();
      expect(stateOf(c).locked, isFalse);
    });
  });

  group('wrong PINs', () {
    test('4 wrong are just wrong; the 5th starts a 30 s wait', () async {
      final c = await startWithPin();
      for (var i = 1; i <= 4; i++) {
        expect(await lockOf(c).unlockWithPin('0000'), PinCheck.wrong);
        expect(stateOf(c).failedAttempts, i);
      }
      expect(await lockOf(c).unlockWithPin('0000'), PinCheck.waiting);
      expect(stateOf(c).retryAt, clock.now.add(const Duration(seconds: 30)));
      expect(stateOf(c).locked, isTrue);
    });

    test('during the wait even the right PIN is refused, and a restart keeps the wait', () async {
      var c = await startWithPin();
      for (var i = 0; i < 5; i++) {
        await lockOf(c).unlockWithPin('0000');
      }
      c.dispose();
      c = await start();
      expect(stateOf(c).failedAttempts, 5);
      expect(lockOf(c).isWaiting(clock.now), isTrue);
      expect(await lockOf(c).unlockWithPin(_pin), PinCheck.waiting);
      expect(stateOf(c).locked, isTrue);

      clock.advance(const Duration(seconds: 30));
      expect(await lockOf(c).unlockWithPin(_pin), PinCheck.ok);
      expect(stateOf(c).failedAttempts, 0);
      expect(stateOf(c).retryAt, isNull);
    });

    test('another wrong PIN after the wait doubles it', () async {
      final c = await startWithPin();
      for (var i = 0; i < 5; i++) {
        await lockOf(c).unlockWithPin('0000');
      }
      clock.advance(const Duration(seconds: 30));
      expect(await lockOf(c).unlockWithPin('0000'), PinCheck.waiting);
      expect(stateOf(c).retryAt, clock.now.add(const Duration(minutes: 1)));
    });
  });

  group('fingerprint / face', () {
    test('turning it on needs a successful scan', () async {
      final c = await startWithPin();
      await lockOf(c).unlockWithPin(_pin);
      biometric.succeeds = false;
      expect(await lockOf(c).setBiometric(enabled: true, reason: 'r'), isFalse);
      expect(stateOf(c).biometricEnabled, isFalse);

      biometric.succeeds = true;
      expect(await lockOf(c).setBiometric(enabled: true, reason: 'r'), isTrue);
      expect(stateOf(c).biometricEnabled, isTrue);
    });

    test('unlocks when on, and clears wrong PINs', () async {
      final c = await startWithPin(withBiometric: true);
      await lockOf(c).unlockWithPin('0000');
      expect(await lockOf(c).unlockWithBiometric('r'), isTrue);
      expect(stateOf(c).locked, isFalse);
      expect(stateOf(c).failedAttempts, 0);
    });

    test('a cancelled scan leaves it locked', () async {
      final c = await startWithPin(withBiometric: true);
      biometric.succeeds = false;
      expect(await lockOf(c).unlockWithBiometric('r'), isFalse);
      expect(stateOf(c).locked, isTrue);
    });

    test('not used when off', () async {
      final c = await startWithPin();
      expect(await lockOf(c).unlockWithBiometric('r'), isFalse);
      expect(biometric.prompts, 0);
      expect(stateOf(c).locked, isTrue);
    });
  });

  test('turning off needs the right PIN, and the next start is not locked', () async {
    final c = await startWithPin();
    await lockOf(c).unlockWithPin(_pin);
    expect(await lockOf(c).disable('0000'), isFalse);
    expect(stateOf(c).enabled, isTrue);
    expect(await lockOf(c).disable(_pin), isTrue);
    expect(stateOf(c).enabled, isFalse);
    c.dispose();

    final restarted = await start();
    expect(stateOf(restarted).locked, isFalse);
  });

  group('signing out', () {
    test('removes the lock', () async {
      final c = await startWithPin();
      await db.settingsDao.setCurrentProfile(null);
      while (stateOf(c).enabled) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      expect(stateOf(c).locked, isFalse);
      expect(await const FlutterSecureStorage().read(key: 'app_lock.pin_hash'), isNull);
    });

    test('a PIN left from a session that ended while closed is removed at start', () async {
      final first = await start();
      await lockOf(first).enable(_pin);
      first.dispose();
      await db.settingsDao.setCurrentProfile(null);

      final c = await start();
      expect(stateOf(c).enabled, isFalse);
      expect(stateOf(c).locked, isFalse);
      expect(await const FlutterSecureStorage().read(key: 'app_lock.pin_hash'), isNull);
    });
  });
}
