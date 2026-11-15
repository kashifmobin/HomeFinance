import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/money/currency.dart';
import 'package:home_ledger/core/money/money.dart';

Money rs(int minor) => Money.minor(minor, Currency.pkr);

void main() {
  group('construction', () {
    test('keeps minor units exactly', () {
      expect(rs(125050).minor, 125050);
      expect(const Money.zero(Currency.pkr).isZero, isTrue);
    });

    test('enforces the same cap as the API', () {
      expect(rs(Money.maxMinor).minor, Money.maxMinor);
      expect(() => rs(Money.maxMinor + 1), throwsRangeError);
      expect(() => rs(-Money.maxMinor - 1), throwsRangeError);
    });
  });

  group('tryParse', () {
    final cases = <String, int?>{
      '1250': 125000,
      '1250.5': 125050,
      '1250.50': 125050,
      '0.05': 5,
      '.5': 50,
      '5.': 500,
      '1,250.50': 125050,
      '1,250,000': 125000000,
      '12,50,000': 125000000, // lakh grouping
      ' 1 250 ': 125000,
      '-20': -2000,
      '+20': 2000,
      '-0': 0,
      '۱۲۵۰٫۵۰': 125050, // Urdu digits + Arabic decimal separator
      '١٬٢٥٠': 125000, // Arabic-Indic digits + Arabic thousands separator
      '1250.505': null, // more decimals than PKR allows
      '': null,
      '.': null,
      '-': null,
      'abc': null,
      '12a': null,
      '1..2': null,
      '1.2.3': null,
      ',100': null,
      '100,': null,
      '1,,00': null,
      '1.000,50': null, // European format is ambiguous: reject
      'Rs 100': null, // symbols are not part of typed input
      '1e5': null,
      '99999999999999999999': null,
      '10000000000000.01': null, // just over the cap
    };
    cases.forEach((input, expected) {
      test('"$input" -> $expected', () {
        expect(Money.tryParse(input, Currency.pkr)?.minor, expected);
      });
    });

    test('accepts exactly the cap', () {
      expect(Money.tryParse('10000000000000', Currency.pkr)?.minor, Money.maxMinor);
    });
  });

  group('arithmetic', () {
    test('adds and subtracts exactly (no float drift)', () {
      var total = const Money.zero(Currency.pkr);
      for (var i = 0; i < 10; i++) {
        total += rs(10); // 0.10 ten times
      }
      expect(total, rs(100));
      expect(rs(30) - rs(10), rs(20));
      expect(-rs(5), rs(-5));
      expect(rs(-5).abs(), rs(5));
    });

    test('refuses to mix currencies', () {
      final usd = Money.minor(100, Currency.usd);
      expect(() => rs(100) + usd, throwsArgumentError);
      expect(() => rs(100) - usd, throwsArgumentError);
      expect(() => rs(100).compareTo(usd), throwsArgumentError);
    });

    test('times multiplies and guards overflow', () {
      expect(rs(1999).times(3), rs(5997));
      expect(rs(1999).times(0), rs(0));
      expect(rs(1999).times(-2), rs(-3998));
      expect(() => rs(Money.maxMinor).times(2), throwsRangeError);
      expect(() => rs(2).times(1 << 62), throwsRangeError);
    });

    test('sums past the cap throw', () {
      expect(() => rs(Money.maxMinor) + rs(1), throwsRangeError);
    });
  });

  group('split and allocate', () {
    test('split gives leftover paisa to the first parts and sums exactly', () {
      expect(rs(10000).split(3), [rs(3334), rs(3333), rs(3333)]);
      expect(rs(10001).split(3), [rs(3334), rs(3334), rs(3333)]);
      expect(rs(-10000).split(3), [rs(-3334), rs(-3333), rs(-3333)]);
      expect(rs(2).split(5), [rs(1), rs(1), rs(0), rs(0), rs(0)]);
    });

    test('split always sums to the original', () {
      for (final minor in [0, 1, 7, 99, 100, 12345, -12345, Money.maxMinor]) {
        for (var parts = 1; parts <= 9; parts++) {
          final sum = rs(minor).split(parts).fold(rs(0), (a, b) => a + b);
          expect(sum, rs(minor), reason: '$minor / $parts');
        }
      }
    });

    test('allocate by ratios', () {
      expect(rs(10000).allocate([2, 1]), [rs(6667), rs(3333)]);
      expect(rs(100).allocate([1, 0, 1]), [rs(50), rs(0), rs(50)]);
      expect(rs(101).allocate([0, 1, 1]), [rs(0), rs(51), rs(50)]);
      expect(
        rs(Money.maxMinor).allocate([1000000, 1]).fold(rs(0), (a, b) => a + b),
        rs(Money.maxMinor),
      );
    });

    test('rejects bad parts and ratios', () {
      expect(() => rs(100).split(0), throwsArgumentError);
      expect(() => rs(100).allocate([]), throwsArgumentError);
      expect(() => rs(100).allocate([0, 0]), throwsArgumentError);
      expect(() => rs(100).allocate([1, -1]), throwsArgumentError);
    });
  });

  group('percentOf (budget thresholds)', () {
    test('rounds down with integer math', () {
      expect(rs(7999).percentOf(rs(10000)), 79); // still "under 80%"
      expect(rs(8000).percentOf(rs(10000)), 80);
      expect(rs(10000).percentOf(rs(10000)), 100);
      expect(rs(10001).percentOf(rs(10000)), 100); // over budget but < 101%
      expect(rs(25000).percentOf(rs(10000)), 250);
      expect(rs(0).percentOf(rs(10000)), 0);
      expect(rs(-1).percentOf(rs(10000)), -1); // floor, not truncate
    });

    test('works at the cap without overflow', () {
      expect(rs(Money.maxMinor).percentOf(rs(Money.maxMinor)), 100);
    });

    test('needs a positive total', () {
      expect(() => rs(10).percentOf(rs(0)), throwsArgumentError);
      expect(() => rs(10).percentOf(rs(-100)), throwsArgumentError);
    });
  });

  group('comparison and equality', () {
    test('orders by amount', () {
      expect(rs(1) < rs(2), isTrue);
      expect(rs(2) >= rs(2), isTrue);
      expect([rs(3), rs(1), rs(2)]..sort(), [rs(1), rs(2), rs(3)]);
    });

    test('equal only with same amount and currency', () {
      expect(rs(100), rs(100));
      expect(rs(100).hashCode, rs(100).hashCode);
      expect(rs(100) == Money.minor(100, Currency.usd), isFalse);
    });

    test('toString is for debugging, not display', () {
      expect(rs(125050).toString(), 'Money(PKR 125050)');
    });
  });

  group('Currency', () {
    test('looks up supported codes', () {
      expect(Currency.tryFromCode('PKR'), Currency.pkr);
      expect(Currency.tryFromCode('XXX'), isNull);
      expect(Currency.pkr.minorPerMajor, 100);
    });
  });
}
