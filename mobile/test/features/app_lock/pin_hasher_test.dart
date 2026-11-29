import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/features/app_lock/data/pin_hasher.dart';

void main() {
  final hasher = PinHasher(iterations: 10);

  test('the right PIN matches, a wrong one does not', () async {
    final encoded = await hasher.hash('2468');
    expect(await hasher.verify('2468', encoded), isTrue);
    expect(await hasher.verify('2469', encoded), isFalse);
    expect(await hasher.verify('', encoded), isFalse);
  });

  test('never contains the PIN, and the salt differs each time', () async {
    final a = await hasher.hash('2468');
    final b = await hasher.hash('2468');
    expect(a, isNot(contains('2468')));
    expect(a, isNot(b));
    expect(a, startsWith(r'pbkdf2-sha256$10$'));
  });

  test('checks with the iteration count stored in the hash', () async {
    final old = await PinHasher(iterations: 5).hash('1357');
    expect(await hasher.verify('1357', old), isTrue);
  });

  test('anything malformed never matches', () async {
    for (final bad in [
      '',
      'x',
      r'md5$10$aa$bb',
      r'pbkdf2-sha256$0$aa$bb',
      r'pbkdf2-sha256$10$!!$bb',
    ]) {
      expect(await hasher.verify('1234', bad), isFalse, reason: bad);
    }
  });

  test('production cost is set', () {
    expect(PinHasher().iterations, PinHasher.defaultIterations);
    expect(PinHasher.defaultIterations, greaterThanOrEqualTo(10000));
  });
}
