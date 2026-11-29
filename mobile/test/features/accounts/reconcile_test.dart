import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/core/money/currency.dart';
import 'package:home_ledger/core/money/money.dart';
import 'package:home_ledger/features/accounts/data/accounts_repository.dart';
import 'package:home_ledger/features/accounts/domain/reconcile.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../core/db/test_database.dart';

Money pkr(int minor) => Money.minor(minor, Currency.pkr);

void main() {
  late AppDatabase db;
  late AccountsRepository repo;
  final now = DateTime.utc(2026, 11, 29, 10);

  setUp(() async {
    db = openTestDatabase();
    await insertProfile(db, 'p-1');
    await db.settingsDao.setCurrentProfile('p-1');
    await insertAccount(db, 'cash', opening: 1240000); // Rs 12,400
    repo = AccountsRepository(db.accountsDao, db.settingsDao, db.transactionsDao, clock: () => now);
  });
  tearDown(() => db.close());

  group('reconcileDue (every 7 days)', () {
    AccountRow row({required DateTime created, DateTime? checked, DateTime? archived}) =>
        AccountRow(
          id: 'a',
          ownerProfileId: 'p-1',
          name: 'Cash',
          type: AccountType.cash,
          currency: 'PKR',
          openingBalance: 0,
          archivedAt: archived,
          reconciledAt: checked,
          createdAt: created,
          updatedAt: created,
          version: 1,
        );

    test('from creation when never checked', () {
      expect(reconcileDue(row(created: now.subtract(const Duration(days: 6))), now), isFalse);
      expect(reconcileDue(row(created: now.subtract(const Duration(days: 7))), now), isTrue);
    });

    test('from the last check', () {
      final old = now.subtract(const Duration(days: 30));
      expect(
        reconcileDue(row(created: old, checked: now.subtract(const Duration(days: 2))), now),
        isFalse,
      );
      expect(
        reconcileDue(row(created: old, checked: now.subtract(const Duration(days: 8))), now),
        isTrue,
      );
    });

    test('never for archived accounts', () {
      final old = now.subtract(const Duration(days: 30));
      expect(reconcileDue(row(created: old, archived: old), now), isFalse);
    });
  });

  test('a lower real balance adds one negative adjustment; history untouched', () async {
    final expense = await insertTxn(db, type: TxnType.expense, account: 'cash', amount: 40000);
    final diff = await repo.reconcile('cash', pkr(1150000)); // in app: 1,200,000
    expect(diff, pkr(-50000));
    expect(await db.accountsDao.balanceOf('cash'), pkr(1150000));

    final rows = await db.select(db.transactions).get();
    expect(rows, hasLength(2));
    final adj = rows.singleWhere((r) => r.type == TxnType.adjustment);
    expect(
      (adj.amount, adj.accountId, adj.profileId, adj.occurredOn),
      (-50000, 'cash', 'p-1', '2026-11-29'),
    );
    expect((await db.transactionsDao.findById(expense))!.version, 1);

    // Adjustments are not income or expense.
    final totals = await db.transactionsDao.periodTotals(
      'p-1',
      from: '2026-11-01',
      to: '2026-11-30',
    );
    expect((totals.income.minor, totals.expense.minor), (0, 40000));
  });

  test('a higher real balance adds a positive adjustment', () async {
    expect(await repo.reconcile('cash', pkr(1300000)), pkr(60000));
    expect(await db.accountsDao.balanceOf('cash'), pkr(1300000));
  });

  test('the same balance adds nothing but records the check', () async {
    expect(await repo.reconcile('cash', pkr(1240000)), pkr(0));
    expect(await db.select(db.transactions).get(), isEmpty);
    final a = (await db.accountsDao.findById('cash'))!;
    expect(a.reconciledAt, now);
    expect(a.version, 2);
    expect(reconcileDue(a, now.add(const Duration(days: 6))), isFalse);
  });

  test("another profile's account cannot be reconciled", () async {
    await insertProfile(db, 'p-2');
    await insertAccount(db, 'theirs', owner: 'p-2');
    await expectLater(
      repo.reconcile('theirs', pkr(1)),
      throwsA(
        isA<AccountSaveException>().having((e) => e.error, 'error', AccountSaveError.notFound),
      ),
    );
    expect(await db.select(db.transactions).get(), isEmpty);
  });

  test('after an adjustment the opening balance counts as locked', () async {
    await repo.reconcile('cash', pkr(1));
    expect(await repo.hasTransactions('cash'), isTrue);
  });
}
