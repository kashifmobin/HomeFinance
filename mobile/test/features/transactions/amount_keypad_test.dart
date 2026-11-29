import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/money/currency.dart';
import 'package:home_ledger/core/money/money.dart';
import 'package:home_ledger/features/transactions/domain/amount_keypad.dart';

String type(List<KeypadKey> keys) {
  var t = '';
  for (final k in keys) {
    t = AmountKeypad.press(t, k, Currency.pkr);
  }
  return t;
}

const d1 = DigitKey('1');
const d5 = DigitKey('5');
const d0 = DigitKey('0');
const d00 = DigitKey('00');
const dot = DecimalKey();
const back = BackspaceKey();

void main() {
  test('digits, 00 and backspace', () {
    expect(type([d1, d5, d0]), '150');
    expect(type([d1, d5, d00]), '1500');
    expect(type([d1, d5, d0, back]), '15');
    expect(type([back]), '');
  });

  test('no leading zeros', () {
    expect(type([d0, d0, d5]), '5');
    expect(type([d00]), '0');
    expect(type([d0, dot, d5]), '0.5');
  });

  test('decimal point once, and at most 2 paisa digits', () {
    expect(type([dot]), '0.');
    expect(type([d1, dot, dot, d5]), '1.5');
    expect(type([d1, dot, d5, d0, d5]), '1.50');
    expect(type([d1, dot, d00]), '1.00');
    expect(type([d1, dot, d5, d00]), '1.50');
  });

  test('never goes past the money cap', () {
    var t = '';
    for (var i = 0; i < 20; i++) {
      t = AmountKeypad.press(t, d1, Currency.pkr);
    }
    expect(Money.tryParse(t, Currency.pkr), isNotNull);
    expect(t.length, lessThanOrEqualTo(13));
  });

  test('value is null for nothing or zero', () {
    expect(AmountKeypad.value('', Currency.pkr), isNull);
    expect(AmountKeypad.value('0.', Currency.pkr), isNull);
    expect(AmountKeypad.value('0.00', Currency.pkr), isNull);
    expect(AmountKeypad.value('150', Currency.pkr), Money.minor(15000, Currency.pkr));
    expect(AmountKeypad.value('1.5', Currency.pkr), Money.minor(150, Currency.pkr));
  });
}
