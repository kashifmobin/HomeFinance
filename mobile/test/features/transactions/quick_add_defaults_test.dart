import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/transactions/domain/quick_add_defaults.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../core/db/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = openTestDatabase();
    await insertProfile(db, 'p-1');
    await insertAccount(db, 'cash');
    await insertAccount(db, 'jc', type: AccountType.wallet);
  });
  tearDown(() => db.close());

  Future<List<AccountRow>> accounts() async => [
    for (final b in await db.accountsDao.watchBalances('p-1').first) b.account,
  ];

  test('first use: first account, its method, no category', () async {
    final d = QuickAddDefaults.resolve(last: null, openAccounts: await accounts(), categories: {});
    expect((d.account?.id, d.method, d.category), ('cash', PayMethod.cash, null));
  });

  test('last entry of the type: its account, method and category', () async {
    final food = (await db.categoriesDao.findBySystemKey('food_groceries'))!;
    await insertTxn(db, id: 'old', type: TxnType.expense, account: 'cash', amount: 1);
    await insertTxn(
      db,
      id: 'new',
      type: TxnType.expense,
      account: 'jc',
      amount: 1,
      category: food.id,
    );
    await insertTxn(db, id: 'inc', type: TxnType.income, account: 'cash', amount: 1);
    await (db.update(db.transactions)..where((t) => t.id.equals('new'))).write(
      TransactionsCompanion(
        method: const Value(PayMethod.jazzcash),
        createdAt: Value(fixtureTime.add(const Duration(minutes: 1))),
      ),
    );
    final last = await db.transactionsDao.lastEntered('p-1', TxnType.expense);
    expect(last?.id, 'new');
    final d = QuickAddDefaults.resolve(
      last: last,
      openAccounts: await accounts(),
      categories: {food.id: food},
    );
    expect((d.account?.id, d.method, d.category?.id), ('jc', PayMethod.jazzcash, food.id));
  });

  test('an archived account or category is not reused', () async {
    final food = (await db.categoriesDao.findBySystemKey('food_groceries'))!;
    await insertTxn(
      db,
      id: 't',
      type: TxnType.expense,
      account: 'jc',
      amount: 1,
      category: food.id,
    );
    final last = await db.transactionsDao.lastEntered('p-1', TxnType.expense);
    final open = (await accounts()).where((a) => a.id != 'jc').toList();
    final d = QuickAddDefaults.resolve(last: last, openAccounts: open, categories: {food.id: food});
    expect((d.account?.id, d.method, d.category), ('cash', PayMethod.cash, null));

    final archived = food.copyWith(archivedAt: Value(fixtureTime));
    final d2 = QuickAddDefaults.resolve(
      last: last,
      openAccounts: await accounts(),
      categories: {food.id: archived},
    );
    expect(d2.category, isNull);
  });
}
