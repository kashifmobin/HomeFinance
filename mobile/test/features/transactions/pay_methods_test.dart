import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/core/money/currency.dart';
import 'package:home_ledger/features/accounts/domain/account_kind.dart';
import 'package:home_ledger/features/transactions/domain/entry_draft.dart';
import 'package:home_ledger/features/transactions/presentation/entry_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../core/db/test_database.dart';
import '../../helpers/fake_api.dart';
import '../../helpers/test_app.dart';

EntryDraft draft(PayMethod method, String label) => EntryDraft(
  type: EntryType.expense,
  amountText: '100',
  currency: Currency.pkr,
  accountId: 'cash',
  method: method,
  purpose: PurposeType.spend,
  occurredOn: DateTime(2026, 11, 29),
  methodLabel: label,
);

void main() {
  test('new methods keep stable stored values', () {
    expect(
      [
        PayMethod.cardOnline,
        PayMethod.raast,
        PayMethod.nayapay,
        PayMethod.sadapay,
      ].map((m) => m.dbValue),
      ['card_online', 'raast', 'nayapay', 'sadapay'],
    );
    expect(const PayMethodConverter().fromSql('nayapay'), PayMethod.nayapay);
  });

  test('NayaPay and SadaPay accounts default to their own method', () {
    expect(AccountKind.of(AccountType.wallet, 'NayaPay'), AccountKind.nayapay);
    expect(defaultMethodFor(AccountKind.nayapay), PayMethod.nayapay);
    expect(defaultMethodFor(AccountKind.sadapay), PayMethod.sadapay);
  });

  test('an own name is kept only for "other", trimmed, up to 40 characters', () {
    expect(draft(PayMethod.other, '  Meezan   app ').validate()!.methodLabel, 'Meezan app');
    expect(draft(PayMethod.cash, 'Meezan app').validate()!.methodLabel, isNull);
    expect(draft(PayMethod.other, '').validate()!.methodLabel, isNull);
    expect(draft(PayMethod.other, 'x' * 41).errors(), {
      'method': EntryFieldError.methodLabelTooLong,
    });
  });

  test('used names: most recent first, one per name ignoring case', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    await insertProfile(db, 'p-1');
    await insertAccount(db, 'cash');
    var minute = 0;
    for (final label in ['Bykea', 'meezan app', 'Meezan app']) {
      final id = await insertTxn(db, type: TxnType.expense, account: 'cash', amount: 1);
      await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          method: const Value(PayMethod.other),
          methodLabel: Value(label),
          createdAt: Value(fixtureTime.add(Duration(minutes: minute++))),
        ),
      );
    }
    expect(await db.transactionsDao.usedMethodLabels('p-1'), ['Meezan app', 'Bykea']);
  });

  testWidgets('pick "Other, type a name" in the full form', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: ApiFixtures.profileId);
    await tester.tap(find.text('Add entry'));
    await settle(tester);
    await tester.tap(find.text('More details'));
    await settle(tester);
    expect(find.byType(EntryScreen), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '500');

    final form = find
        .descendant(of: find.byType(EntryScreen), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.text('Payment method'), 100, scrollable: form);
    await tester.tap(find.text('Payment method'));
    await settle(tester);
    expect(find.text('NayaPay'), findsOneWidget);
    expect(find.text('Card (online)'), findsOneWidget);
    final other = find.text('Other, type a name');
    await tester.scrollUntilVisible(
      other,
      100,
      scrollable: find
          .descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable))
          .first,
    );
    await tester.tap(other);
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Meezan app');
    await tester.tap(find.text('Use this name'));
    await settle(tester);
    expect(find.text('Meezan app'), findsOneWidget);

    final save = find.widgetWithText(FilledButton, 'Save');
    await tester.scrollUntilVisible(save, 100, scrollable: form);
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await settle(tester);
    final row = (await db.select(db.transactions).get()).single;
    expect((row.method, row.methodLabel), (PayMethod.other, 'Meezan app'));
  });
}
