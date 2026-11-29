import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/core/money/currency.dart';
import 'package:home_ledger/core/money/money.dart';

import 'ledger_fixtures.dart';
import 'test_database.dart';

Money pkr(int minor) => Money.minor(minor, Currency.pkr);

void main() {
  late AppDatabase db;

  setUp(() async {
    db = openTestDatabase();
    await insertProfile(db, 'p-1');
    await insertAccount(db, 'bank');
    await insertAccount(db, 'cash');
  });
  tearDown(() => db.close());

  group('periodTotals', () {
    test('counts income and expense only: transfers and adjustments are neither', () async {
      await insertTxn(db, type: TxnType.income, account: 'bank', amount: 100000);
      await insertTxn(db, type: TxnType.expense, account: 'bank', amount: 30000);
      await insertTxn(db, type: TxnType.expense, account: 'cash', amount: 5000);
      await insertTxn(db, type: TxnType.transfer, account: 'bank', to: 'cash', amount: 20000);
      await insertTxn(db, type: TxnType.adjustment, account: 'cash', amount: -700);
      await insertTxn(db, type: TxnType.adjustment, account: 'cash', amount: 900);

      final t = await db.transactionsDao.periodTotals('p-1', from: '2026-11-01', to: '2026-11-30');
      expect(t.income, pkr(100000));
      expect(t.expense, pkr(35000));
    });

    test('uses inclusive dates and skips deleted rows', () async {
      await insertTxn(db, type: TxnType.expense, account: 'cash', amount: 1, on: '2026-10-31');
      await insertTxn(db, type: TxnType.expense, account: 'cash', amount: 10, on: '2026-11-01');
      await insertTxn(db, type: TxnType.expense, account: 'cash', amount: 100, on: '2026-11-30');
      await insertTxn(db, type: TxnType.expense, account: 'cash', amount: 1000, on: '2026-12-01');
      final gone = await insertTxn(db, type: TxnType.expense, account: 'cash', amount: 10000);
      await db.transactionsDao.softDelete(gone, at: fixtureTime);

      final t = await db.transactionsDao.periodTotals('p-1', from: '2026-11-01', to: '2026-11-30');
      expect(t.expense, pkr(110));
      expect(t.income, pkr(0));
    });
  });

  group('soft delete and undo (TXN-06)', () {
    test('hides the row, keeps it in the table and bumps the version', () async {
      final id = await insertTxn(db, type: TxnType.expense, account: 'cash', amount: 500);
      final later = DateTime.utc(2026, 11, 21);

      expect(await db.transactionsDao.softDelete(id, at: later), isTrue);
      expect(await db.transactionsDao.findById(id), isNull);
      expect(await db.transactionsDao.softDelete(id, at: later), isFalse);

      final raw = await db.select(db.transactions).getSingle();
      expect(raw.deletedAt, later);
      expect(raw.updatedAt, later);
      expect(raw.version, 2);

      expect(await db.transactionsDao.restore(id, at: later), isTrue);
      expect((await db.transactionsDao.findById(id))?.version, 3);
      expect(await db.transactionsDao.restore(id, at: later), isFalse);
    });

    test('the recent list updates live', () async {
      final seen = <List<String>>[];
      final sub = db.transactionsDao
          .watchRecent('p-1')
          .listen((rows) => seen.add([for (final r in rows) r.id]));
      await pumpEventQueue();
      await insertTxn(
        db,
        type: TxnType.expense,
        account: 'cash',
        amount: 1,
        id: 'old',
        on: '2026-11-01',
      );
      await insertTxn(
        db,
        type: TxnType.expense,
        account: 'cash',
        amount: 1,
        id: 'new',
        on: '2026-11-02',
      );
      await pumpEventQueue();
      await db.transactionsDao.softDelete('new', at: fixtureTime);
      await pumpEventQueue();
      expect(seen.first, isEmpty);
      expect(seen[seen.length - 2], ['new', 'old']);
      expect(seen.last, ['old']);
      await sub.cancel();
    });
  });

  group('the database enforces money invariants', () {
    Future<void> rejects(Future<Object?> insert, String why) =>
        expectLater(insert, throwsA(isA<Exception>()), reason: why);

    test('amounts', () async {
      await rejects(insertTxn(db, type: TxnType.expense, account: 'cash', amount: 0), 'zero');
      await rejects(
        insertTxn(db, type: TxnType.expense, account: 'cash', amount: -1),
        'negative expense',
      );
      await rejects(
        insertTxn(db, type: TxnType.income, account: 'cash', amount: -1),
        'negative income',
      );
      await rejects(
        insertTxn(db, type: TxnType.transfer, account: 'cash', to: 'bank', amount: -1),
        'negative transfer',
      );
      await rejects(
        insertTxn(db, type: TxnType.adjustment, account: 'cash', amount: 0),
        'zero adjustment',
      );
      await rejects(
        insertTxn(db, type: TxnType.expense, account: 'cash', amount: Money.maxMinor + 1),
        'over the cap',
      );
      // Allowed: a downward adjustment and the cap itself.
      await insertTxn(db, type: TxnType.adjustment, account: 'cash', amount: -100);
      await insertTxn(db, type: TxnType.income, account: 'cash', amount: Money.maxMinor);
    });

    test('transfer legs', () async {
      await rejects(insertTxn(db, type: TxnType.transfer, account: 'cash', amount: 1), 'no target');
      await rejects(
        insertTxn(db, type: TxnType.transfer, account: 'cash', to: 'cash', amount: 1),
        'to itself',
      );
      await rejects(
        insertTxn(db, type: TxnType.expense, account: 'cash', to: 'bank', amount: 1),
        'target on a non-transfer',
      );
      await rejects(
        insertTxn(db, type: TxnType.transfer, account: 'cash', to: 'ghost', amount: 1),
        'unknown target account',
      );
    });

    test('references', () async {
      await rejects(insertTxn(db, type: TxnType.expense, account: 'ghost', amount: 1), 'account');
      await rejects(
        insertTxn(db, type: TxnType.expense, account: 'cash', amount: 1, category: 'ghost'),
        'category',
      );
    });
  });

  test('payment methods are stored as the server\'s snake_case values', () async {
    final id = await insertTxn(db, type: TxnType.expense, account: 'cash', amount: 1);
    await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
      const TransactionsCompanion(method: Value(PayMethod.bankTransfer)),
    );
    final raw = await db
        .customSelect('SELECT method FROM transactions WHERE id = ?', variables: [Variable(id)])
        .getSingle();
    expect(raw.read<String>('method'), 'bank_transfer');
    expect((await db.transactionsDao.findById(id))?.method, PayMethod.bankTransfer);
  });
}
