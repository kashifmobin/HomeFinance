import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/money/currency.dart';
import 'package:home_ledger/core/money/money.dart';
import 'package:home_ledger/core/money/money_formatter.dart';

Money rs(int minor) => Money.minor(minor, Currency.pkr);

void main() {
  final en = MoneyFormatter('en');
  final ur = MoneyFormatter('ur');
  final lri = String.fromCharCode(0x2066);
  final pdi = String.fromCharCode(0x2069);

  group('English', () {
    test('formats rupees and paisa', () {
      expect(en.format(rs(125050)), 'Rs 1,250.50');
      expect(en.format(rs(5)), 'Rs 0.05');
      expect(en.format(rs(0)), 'Rs 0.00');
      expect(en.format(rs(100000000)), 'Rs 1,000,000.00');
    });

    test('signs', () {
      expect(en.format(rs(-125050)), '-Rs 1,250.50');
      expect(en.format(rs(50000), showPlus: true), '+Rs 500.00');
      expect(en.format(rs(0), showPlus: true), 'Rs 0.00');
    });

    test('can hide .00 but never real paisa', () {
      expect(en.format(rs(125000), hideZeroFraction: true), 'Rs 1,250');
      expect(en.format(rs(125050), hideZeroFraction: true), 'Rs 1,250.50');
    });

    test('formats the largest amount exactly', () {
      expect(en.format(rs(Money.maxMinor)), 'Rs 10,000,000,000,000.00');
      expect(en.format(rs(Money.maxMinor - 1)), 'Rs 9,999,999,999,999.99');
    });

    test('other currencies use their code', () {
      expect(en.format(Money.minor(1999, Currency.usd)), 'USD 19.99');
    });
  });

  group('Urdu', () {
    test('keeps the amount left-to-right inside RTL text', () {
      final s = ur.format(rs(125050));
      expect(s.startsWith(lri), isTrue);
      expect(s.endsWith(pdi), isTrue);
      final inner = s.substring(1, s.length - 1);
      expect(inner, startsWith('Rs '));
      expect(inner, contains('1'));
      expect(inner, endsWith('50'));
    });
  });
}
