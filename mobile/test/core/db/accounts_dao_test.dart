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
  });
  tearDown(() => db.close());

  group('derived balance (opening + income − expense ± transfers ± adjustments)', () {
    test('an account with no transactions has its opening balance', () async {
      await insertAccount(db, 'cash', opening: 150000);
      expect(await db.accountsDao.balanceOf('cash'), pkr(150000));
    });

    test('mixes every transaction type correctly', () async {
      await insertAccount(db, 'bank', opening: 1000000); // Rs 10,000
      await insertAccount(db, 'cash', opening: 50000); // Rs 500

      await insertTxn(db, type: TxnType.income, account: 'bank', amount: 8000000); // salary
      await insertTxn(db, type: TxnType.expense, account: 'bank', amount: 250000); // bill
      await insertTxn(db, type: TxnType.transfer, account: 'bank', to: 'cash', amount: 500000);
      await insertTxn(db, type: TxnType.expense, account: 'cash', amount: 15000); // chai
      await insertTxn(db, type: TxnType.adjustment, account: 'cash', amount: -5000); // lost
      await insertTxn(db, type: TxnType.adjustment, account: 'bank', amount: 1234); // profit

      // bank: 1,000,000 + 8,000,000 − 250,000 − 500,000 + 1,234
      expect(await db.accountsDao.balanceOf('bank'), pkr(8251234));
      // cash: 50,000 + 500,000 − 15,000 − 5,000
      expect(await db.accountsDao.balanceOf('cash'), pkr(530000));
    });

    test('a transfer moves money but leaves the total unchanged', () async {
      await insertAccount(db, 'bank', opening: 100000);
      await insertAccount(db, 'wallet', opening: 0, type: AccountType.wallet);
      final before = await db.accountsDao.watchTotals('p-1').first;

      await insertTxn(db, type: TxnType.transfer, account: 'bank', to: 'wallet', amount: 40000);

      expect(await db.accountsDao.balanceOf('bank'), pkr(60000));
      expect(await db.accountsDao.balanceOf('wallet'), pkr(40000));
      expect(await db.accountsDao.watchTotals('p-1').first, before);
    });

    test('soft-deleted transactions stop counting, and count again when restored', () async {
      await insertAccount(db, 'cash', opening: 10000);
      final id = await insertTxn(db, type: TxnType.expense, account: 'cash', amount: 3000);
      expect(await db.accountsDao.balanceOf('cash'), pkr(7000));

      await db.transactionsDao.softDelete(id, at: fixtureTime);
      expect(await db.accountsDao.balanceOf('cash'), pkr(10000));

      await db.transactionsDao.restore(id, at: fixtureTime);
      expect(await db.accountsDao.balanceOf('cash'), pkr(7000));
    });

    test('a deleted account or an unknown id has no balance', () async {
      await insertAccount(db, 'cash');
      await (db.update(
        db.accounts,
      )..where((a) => a.id.equals('cash'))).write(AccountsCompanion(deletedAt: Value(fixtureTime)));
      expect(await db.accountsDao.balanceOf('cash'), isNull);
      expect(await db.accountsDao.balanceOf('nope'), isNull);
    });

    test('a balance can go negative (e.g. a card)', () async {
      await insertAccount(db, 'card', type: AccountType.card);
      await insertTxn(db, type: TxnType.expense, account: 'card', amount: 99900);
      expect(await db.accountsDao.balanceOf('card'), pkr(-99900));
    });
  });

  group('watchBalances and watchTotals', () {
    test('list only the profile\'s live accounts, open ones first', () async {
      await insertProfile(db, 'p-2');
      await insertAccount(db, 'old', archivedAt: fixtureTime, opening: 100);
      await insertAccount(db, 'b', createdAt: DateTime.utc(2026, 11, 2), opening: 200);
      await insertAccount(db, 'a', createdAt: DateTime.utc(2026, 11, 1), opening: 300);
      await insertAccount(db, 'theirs', owner: 'p-2', opening: 999);

      final list = await db.accountsDao.watchBalances('p-1').first;
      expect(list.map((b) => b.account.id), ['a', 'b', 'old']);
      expect(list.map((b) => b.balance), [pkr(300), pkr(200), pkr(100)]);
    });

    test('totals are per currency and include archived accounts', () async {
      await insertAccount(db, 'cash', opening: 1000);
      await insertAccount(db, 'old', opening: 500, archivedAt: fixtureTime);
      await insertAccount(db, 'usd', opening: 2500, currency: 'USD');

      final totals = await db.accountsDao.watchTotals('p-1').first;
      expect(totals, {Currency.pkr: pkr(1500), Currency.usd: Money.minor(2500, Currency.usd)});
    });

    test('emit again when a transaction is added', () async {
      await insertAccount(db, 'cash', opening: 1000);
      final seen = <Money>[];
      final sub = db.accountsDao.watchBalances('p-1').listen((l) => seen.add(l.single.balance));
      await pumpEventQueue();
      await insertTxn(db, type: TxnType.income, account: 'cash', amount: 500);
      await pumpEventQueue();
      expect(seen, [pkr(1000), pkr(1500)]);
      await sub.cancel();
    });
  });

  group('account constraints', () {
    test('last4 must be exactly four digits', () async {
      await insertAccount(db, 'ok', last4: '1234');
      for (final bad in ['123', '12345', '12a4', '4111111111111111']) {
        await expectLater(
          insertAccount(db, 'bad-$bad', last4: bad),
          throwsA(isA<Exception>()),
          reason: bad,
        );
      }
    });

    test('an account must belong to an existing profile', () async {
      await expectLater(insertAccount(db, 'x', owner: 'ghost'), throwsA(isA<Exception>()));
    });
  });
}
