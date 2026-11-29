import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/features/app_lock/data/pin_store.dart';

import '../../helpers/app_lock_fakes.dart';

void main() {
  late PinStore store;
  const storage = FlutterSecureStorage();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    store = PinStore(storage, fastPinHasher());
  });

  test('nothing saved means no lock', () async {
    final s = await store.read();
    expect(s.hasPin, isFalse);
    expect(s.biometricEnabled, isFalse);
    expect(s.failedAttempts, 0);
    expect(s.retryAt, isNull);
  });

  test('saves only a hash of the PIN, and checks it', () async {
    await store.setPin('8080');
    final values = await storage.readAll();
    expect(values.values.any((v) => v.contains('8080')), isFalse);
    expect((await store.read()).hasPin, isTrue);
    expect(await store.verify('8080'), isTrue);
    expect(await store.verify('0808'), isFalse);
  });

  test('keeps the wrong-PIN count and wait time', () async {
    final retryAt = DateTime.utc(2026, 11, 21, 9, 0, 30);
    await store.saveFailures(5, retryAt);
    var s = await store.read();
    expect(s.failedAttempts, 5);
    expect(s.retryAt, retryAt);

    await store.saveFailures(0, null);
    s = await store.read();
    expect(s.failedAttempts, 0);
    expect(s.retryAt, isNull);
  });

  test('a new PIN clears the wrong-PIN count', () async {
    await store.saveFailures(6, DateTime.utc(2026));
    await store.setPin('1111');
    expect((await store.read()).failedAttempts, 0);
  });

  test('clear removes everything it saved and nothing else', () async {
    await storage.write(key: 'auth.refresh_token', value: 'r');
    await store.setPin('1111');
    await store.setBiometric(enabled: true);
    await store.saveFailures(5, DateTime.utc(2026));

    await store.clear();

    expect(await storage.readAll(), {'auth.refresh_token': 'r'});
  });
}
