import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';

import 'ledger_fixtures.dart';
import 'test_database.dart';

const food = '00000000-0000-4000-8000-000000000101';
const savings = '00000000-0000-4000-8000-000000000113';

void main() {
  late AppDatabase db;
  var n = 0;

  Future<void> set(String? category, String from, int amount) => db.budgetsDao.setFrom(
    profileId: 'p-1',
    categoryId: category,
    periodStart: from,
    amount: amount,
    at: fixtureTime,
    newId: () => 'b-${n++}',
  );

  Future<Map<String?, (int, int)>> month(
    String start,
    String end, {
    String currency = 'PKR',
  }) async => {
    for (final u in await db.budgetsDao.month(
      'p-1',
      monthStart: start,
      monthEnd: end,
      currency: currency,
    ))
      u.budget.categoryId: (u.budget.amount, u.spentMinor),
  };

  setUp(() async {
    db = openTestDatabase();
    await insertProfile(db, 'p-1');
    await insertAccount(db, 'cash');
    await insertAccount(db, 'bank');
  });
  tearDown(() => db.close());

  test('a budget repeats every month until changed; earlier months keep theirs', () async {
    await set(null, '2026-09-01', 100000);
    await set(null, '2026-11-01', 150000);
    expect(await month('2026-08-01', '2026-08-31'), isEmpty);
    expect((await month('2026-09-01', '2026-09-30'))[null]?.$1, 100000);
    expect((await month('2026-10-01', '2026-10-31'))[null]?.$1, 100000);
    expect((await month('2026-11-01', '2026-11-30'))[null]?.$1, 150000);
    expect((await month('2027-03-01', '2027-03-31'))[null]?.$1, 150000);
  });

  test('changing it again in the same month updates that row and bumps version', () async {
    await set(food, '2026-11-01', 100000);
    await set(food, '2026-11-01', 120000);
    final rows = await db.select(db.budgets).get();
    expect(rows.single.amount, 120000);
    expect(rows.single.version, 2);
  });

  test('amount 0 removes the budget from that month on only', () async {
    await set(food, '2026-09-01', 100000);
    await set(food, '2026-11-01', 0);
    expect((await month('2026-10-01', '2026-10-31'))[food]?.$1, 100000);
    expect(await month('2026-11-01', '2026-11-30'), isEmpty);
  });

  test('spent: category counts its expenses; total counts all expenses except "saved"', () async {
    await set(null, '2026-11-01', 1000000);
    await set(food, '2026-11-01', 300000);
    await insertTxn(
      db,
      type: TxnType.expense,
      account: 'cash',
      amount: 50000,
      category: food,
      on: '2026-11-03',
    );
    await insertTxn(db, type: TxnType.expense, account: 'cash', amount: 20000, on: '2026-11-04');
    final saved = await insertTxn(
      db,
      type: TxnType.expense,
      account: 'cash',
      amount: 70000,
      category: savings,
      on: '2026-11-05',
    );
    await (db.update(db.transactions)..where((t) => t.id.equals(saved))).write(
      const TransactionsCompanion(purpose: Value(PurposeType.save)),
    );
    // Not counted: income, transfers, adjustments, other months, deleted, other currency.
    await insertTxn(db, type: TxnType.income, account: 'cash', amount: 999, on: '2026-11-06');
    await insertTxn(
      db,
      type: TxnType.transfer,
      account: 'bank',
      to: 'cash',
      amount: 999,
      on: '2026-11-06',
    );
    await insertTxn(db, type: TxnType.adjustment, account: 'cash', amount: -999, on: '2026-11-06');
    await insertTxn(
      db,
      type: TxnType.expense,
      account: 'cash',
      amount: 999,
      category: food,
      on: '2026-10-31',
    );
    final gone = await insertTxn(
      db,
      type: TxnType.expense,
      account: 'cash',
      amount: 999,
      category: food,
      on: '2026-11-07',
    );
    await db.transactionsDao.softDelete(gone, at: fixtureTime);
    await insertAccount(db, 'usd', currency: 'USD');
    await insertTxn(
      db,
      type: TxnType.expense,
      account: 'usd',
      amount: 999,
      currency: 'USD',
      category: food,
      on: '2026-11-08',
    );

    final m = await month('2026-11-01', '2026-11-30');
    expect(m[food], (300000, 50000));
    expect(m[null], (1000000, 70000)); // 50,000 + 20,000; the "saved" 70,000 is left out
  });

  test('the database keeps one live row per profile, category and month', () async {
    await set(food, '2026-11-01', 100);
    await expectLater(
      db
          .into(db.budgets)
          .insert(
            BudgetsCompanion.insert(
              id: 'dup',
              profileId: 'p-1',
              categoryId: const Value(food),
              periodStart: '2026-11-01',
              amount: 5,
              createdAt: fixtureTime,
              updatedAt: fixtureTime,
            ),
          ),
      throwsA(isA<Exception>()),
    );
    await expectLater(
      db
          .into(db.budgets)
          .insert(
            BudgetsCompanion.insert(
              id: 'mid',
              profileId: 'p-1',
              periodStart: '2026-11-15',
              amount: 5,
              createdAt: fixtureTime,
              updatedAt: fixtureTime,
            ),
          ),
      throwsA(isA<Exception>()),
      reason: 'must start on the 1st',
    );
  });
}
