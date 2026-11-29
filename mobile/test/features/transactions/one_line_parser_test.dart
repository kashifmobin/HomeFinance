import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/transactions/domain/entry_draft.dart';
import 'package:home_ledger/features/transactions/domain/one_line_parser.dart';

typedef Want = ({
  EntryType type,
  int? minor,
  String? category,
  PayMethod? method,
  String? note,
  String? who,
});

Want p(String line) {
  final r = OneLineParser.parse(line);
  return (
    type: r.type,
    minor: r.amount?.minor,
    category: r.categoryKey,
    method: r.method,
    note: r.note,
    who: r.counterparty,
  );
}

void main() {
  const e = EntryType.expense;
  const i = EntryType.income;

  final samples = <String, Want>{
    'chai 150': (
      type: e,
      minor: 15000,
      category: 'eating_out',
      method: null,
      note: 'chai',
      who: null,
    ),
    'grocery 4200 jazzcash': (
      type: e,
      minor: 420000,
      category: 'food_groceries',
      method: PayMethod.jazzcash,
      note: 'grocery',
      who: null,
    ),
    'eidi Ali 1000': (
      type: i,
      minor: 100000,
      category: 'gift_eidi',
      method: null,
      note: 'eidi Ali',
      who: 'Ali',
    ),
    'Rickshaw 300 cash': (
      type: e,
      minor: 30000,
      category: 'transport_fuel',
      method: PayMethod.cash,
      note: 'Rickshaw',
      who: null,
    ),
    'petrol 2k card': (
      type: e,
      minor: 200000,
      category: 'transport_fuel',
      method: PayMethod.card,
      note: 'petrol',
      who: null,
    ),
    'netflix 1,100 online card': (
      type: e,
      minor: 110000,
      category: 'entertainment',
      method: PayMethod.cardOnline,
      note: 'netflix',
      who: null,
    ),
    'bijli ka bill 3500 nayapay': (
      type: e,
      minor: 350000,
      category: 'utilities',
      method: PayMethod.nayapay,
      note: 'bijli ka bill',
      who: null,
    ),
    'salary 85000 bank': (
      type: i,
      minor: 8500000,
      category: 'salary',
      method: PayMethod.bankTransfer,
      note: 'salary',
      who: null,
    ),
    'tankhwah 1.5k': (
      type: i,
      minor: 150000,
      category: 'salary',
      method: null,
      note: 'tankhwah',
      who: null,
    ),
    'Rs. 450 dawai': (
      type: e,
      minor: 45000,
      category: 'health',
      method: null,
      note: 'dawai',
      who: null,
    ),
    'rs250 doodh': (
      type: e,
      minor: 25000,
      category: 'food_groceries',
      method: null,
      note: 'doodh',
      who: null,
    ),
    'sadqa 500 sadapay': (
      type: e,
      minor: 50000,
      category: 'charity',
      method: PayMethod.sadapay,
      note: 'sadqa',
      who: null,
    ),
    'fees 12,500.50 raast': (
      type: e,
      minor: 1250050,
      category: 'education',
      method: PayMethod.raast,
      note: 'fees',
      who: null,
    ),
    'chai with Ali 200': (
      type: e,
      minor: 20000,
      category: 'eating_out',
      method: null,
      note: 'chai with Ali',
      who: null,
    ),
    'بجلی ۳۵۰۰': (
      type: e,
      minor: 350000,
      category: 'utilities',
      method: null,
      note: 'بجلی',
      who: null,
    ),
    'چائے 150 نقد': (
      type: e,
      minor: 15000,
      category: 'eating_out',
      method: PayMethod.cash,
      note: 'چائے',
      who: null,
    ),
    'نانی سے عیدی 2000': (
      type: i,
      minor: 200000,
      category: 'gift_eidi',
      method: null,
      note: 'نانی سے عیدی',
      who: 'نانی',
    ),
    'something 99': (
      type: e,
      minor: 9900,
      category: null,
      method: null,
      note: 'something',
      who: null,
    ),
    'chai': (type: e, minor: null, category: 'eating_out', method: null, note: 'chai', who: null),
    '150': (type: e, minor: 15000, category: null, method: null, note: null, who: null),
    '': (type: e, minor: null, category: null, method: null, note: null, who: null),
  };

  for (final MapEntry(key: line, value: want) in samples.entries) {
    test('"$line"', () => expect(p(line), want));
  }

  test('only the first amount counts; later numbers stay in the note', () {
    final r = p('bus 50 route 7');
    expect((r.minor, r.note), (5000, 'bus route 7'));
  });

  test('zero, negative and huge amounts are not amounts', () {
    expect(p('chai 0').minor, isNull);
    expect(p('chai -50').minor, isNull);
    expect(p('chai 99999999999999999').minor, isNull);
    expect(p('chai 9999999999999k').minor, isNull);
  });

  test('the first method word wins', () => expect(p('chai 100 cash card').method, PayMethod.cash));
}
