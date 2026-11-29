import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/transactions/domain/entry_search.dart';
import 'package:home_ledger/features/transactions/presentation/activity_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../helpers/fake_api.dart';
import '../../helpers/test_app.dart';

// Regression tests for the issues seen on a phone (Phase 1 manual testing): totals after a
// delete, the Undo bar that never closed, and a long detail line breaking an entry row.

const me = ApiFixtures.profileId;
const food = '00000000-0000-4000-8000-000000000101';
const rent = '00000000-0000-4000-8000-000000000105';

String day(int daysAgo) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day - daysAgo).toIso8601String().substring(0, 10);
}

/// Six expenses this month (so one is older than the 5 shown on Home) and budgets.
Future<AppDatabase> seeded(WidgetTester tester) async {
  // A phone-sized screen (412 x 915 dp), so Home's list shows all of its rows.
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
  await insertAccount(db, 'cash', owner: me, opening: 2500000);
  final today = DateTime.now();
  // Keep every entry inside this month, whatever today's date is.
  final back = today.day > 6 ? 1 : 0;
  await insertTxn(
    db,
    id: 'old',
    type: TxnType.expense,
    account: 'cash',
    amount: 120000,
    profile: me,
    on: day(5 * back),
    category: food,
  );
  await insertTxn(
    db,
    id: 'f1',
    type: TxnType.expense,
    account: 'cash',
    amount: 15000,
    profile: me,
    on: day(4 * back),
    category: food,
  );
  await insertTxn(
    db,
    id: 'f2',
    type: TxnType.expense,
    account: 'cash',
    amount: 15000,
    profile: me,
    on: day(3 * back),
    category: food,
  );
  await insertTxn(
    db,
    id: 'r1',
    type: TxnType.expense,
    account: 'cash',
    amount: 20000,
    profile: me,
    on: day(2 * back),
    category: rent,
  );
  await insertTxn(
    db,
    id: 'r2',
    type: TxnType.expense,
    account: 'cash',
    amount: 20000,
    profile: me,
    on: day(back),
    category: rent,
  );
  await insertTxn(
    db,
    id: 'x',
    type: TxnType.expense,
    account: 'cash',
    amount: 5000,
    profile: me,
    on: day(0),
  );
  for (final (cat, amount) in [(null, 300000), (food, 250000)]) {
    await db.budgetsDao.setFrom(
      profileId: me,
      categoryId: cat,
      periodStart: monthRange(today).from,
      amount: amount,
      at: today,
      newId: () => 'b-${cat ?? 'total'}',
    );
  }
  await settle(tester);
  return db;
}

void main() {
  testWidgets('Home counts entries older than the 5 shown; Money out lists them all', (
    tester,
  ) async {
    await seeded(tester);
    // 1,200 + 150 + 150 + 200 + 200 + 50 = 1,950, though only 5 rows are on Home.
    expect(find.text('Rs 1,950'), findsOneWidget);
    expect(find.byType(EntryListRow), findsNWidgets(5));
    expect(find.text('-Rs 1,200'), findsNothing);

    await tester.tap(find.text('Money out'));
    await settle(tester);
    expect(find.byType(ActivityScreen), findsOneWidget);
    expect(find.text('Filters, 2 on'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('-Rs 1,200'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('-Rs 1,200'), findsOneWidget);
  });

  testWidgets('deleting an entry updates Home, budgets and Recent at once', (tester) async {
    await seeded(tester);
    expect(find.text('Rs 1,950 of Rs 3,000'), findsOneWidget);

    await tester.tap(find.text('-Rs 50'));
    await settle(tester);
    await tester.tap(find.byTooltip('Delete entry'));
    await settle(tester);

    expect(find.text('Rs 1,900'), findsOneWidget); // money out
    expect(find.text('Rs 1,900 of Rs 3,000'), findsOneWidget); // month budget
    expect(find.text('-Rs 50'), findsNothing);
    expect(find.text('-Rs 1,200'), findsOneWidget); // the older entry moves into Recent
  });

  testWidgets('the Undo bar closes on its own', (tester) async {
    await seeded(tester);
    await tester.tap(find.text('-Rs 50'));
    await settle(tester);
    await tester.tap(find.byTooltip('Delete entry'));
    await settle(tester);
    expect(find.text('Entry deleted'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await settle(tester);
    expect(find.text('Entry deleted'), findsNothing);
  });

  testWidgets('a long detail line keeps the amount on the same row', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'bank', owner: me, type: AccountType.bank);
    await (db.update(db.accounts)..where((a) => a.id.equals('bank'))).write(
      const AccountsCompanion(name: Value('Bank Al Habib')),
    );
    final id = await insertTxn(
      db,
      type: TxnType.income,
      account: 'bank',
      amount: 100000,
      profile: me,
      on: day(0),
    );
    await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
      const TransactionsCompanion(
        counterparty: Value('ammi'),
        note: Value('eidi ammi from the family get-together'),
        categoryId: Value('00000000-0000-4000-8000-000000000204'),
      ),
    );
    await settle(tester);
    final title = tester.getCenter(find.text('Gift / Eidi'));
    final amount = tester.getCenter(find.text('+Rs 1,000').last);
    expect((amount.dy - title.dy).abs(), lessThan(24), reason: 'amount sits beside the title');
    expect(
      tester.getTopLeft(find.text('Gift / Eidi')).dx,
      lessThan(120),
      reason: 'title starts at the start',
    );
    expect(tester.takeException(), isNull);
  });
}
