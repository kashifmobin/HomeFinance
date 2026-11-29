import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/features/app_lock/domain/app_lock_policy.dart';

void main() {
  group('PIN rules', () {
    test('4 to 6 digits are valid', () {
      expect(AppLockPolicy.isValidPin('1234'), isTrue);
      expect(AppLockPolicy.isValidPin('123456'), isTrue);
      expect(AppLockPolicy.isValidPin('123'), isFalse);
      expect(AppLockPolicy.isValidPin('1234567'), isFalse);
      expect(AppLockPolicy.isValidPin('12a4'), isFalse);
      expect(AppLockPolicy.isValidPin(''), isFalse);
    });

    test('Urdu digits become 0-9, other characters are dropped, at most 6 kept', () {
      expect(AppLockPolicy.normalizePin('۱۲۳۴'), '1234');
      expect(AppLockPolicy.normalizePin('12 34-5'), '12345');
      expect(AppLockPolicy.normalizePin('12345678'), '123456');
    });
  });

  group('waits after wrong PINs', () {
    test('no wait for the first 4 wrong PINs', () {
      for (var n = 0; n < 5; n++) {
        expect(AppLockPolicy.waitAfter(n), isNull, reason: '$n wrong');
      }
    });

    test('30 s after the 5th, doubling, capped at 15 min', () {
      expect(AppLockPolicy.waitAfter(5), const Duration(seconds: 30));
      expect(AppLockPolicy.waitAfter(6), const Duration(minutes: 1));
      expect(AppLockPolicy.waitAfter(7), const Duration(minutes: 2));
      expect(AppLockPolicy.waitAfter(8), const Duration(minutes: 4));
      expect(AppLockPolicy.waitAfter(9), const Duration(minutes: 8));
      expect(AppLockPolicy.waitAfter(10), const Duration(minutes: 15));
      expect(AppLockPolicy.waitAfter(1000), const Duration(minutes: 15));
    });

    test('tries left before the next wait', () {
      expect(AppLockPolicy.attemptsBeforeWait(1), 4);
      expect(AppLockPolicy.attemptsBeforeWait(4), 1);
      expect(AppLockPolicy.attemptsBeforeWait(7), 1);
    });
  });
}
