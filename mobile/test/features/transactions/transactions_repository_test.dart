import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/core/money/currency.dart';
import 'package:home_ledger/core/money/money.dart';
import 'package:home_ledger/features/transactions/data/transactions_repository.dart';
import 'package:home_ledger/features/transactions/domain/entry_draft.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../core/db/test_database.dart';

EntryInput entry({
  EntryType type = EntryType.expense,
  int amount = 15000,
  String account = 'cash',
  String? to,
  Currency currency = Currency.pkr,
  DateTime? on,
  String? category,
  PurposeType purpose = PurposeType.spend,
}) => EntryInput(
  type: type,
  amount: Money.minor(amount, currency),
  accountId: account,
  toAccountId: to,
  method: PayMethod.jazzcash,
  purpose: purpose,
  occurredOn: on ?? DateTime(2026, 11, 29),
  categoryId: category,
  note: 'chai',
);

void main() {
  late AppDatabase db;
  late TransactionsRepository repo;
  final now = DateTime(2026, 11, 29, 18, 45);

  setUp(() async {
    db = openTestDatabase();
    await insertProfile(db, 'p-1');
    await db.settingsDao.setCurrentProfile('p-1');
    await insertAccount(db, 'cash', opening: 100000);
    repo = TransactionsRepository(
      db.transactionsDao,
      db.accountsDao,
      db.settingsDao,
      clock: () => now,
    );
  });
  tearDown(() => db.close());

  test('saves an expense offline and the balance drops', () async {
    final food = (await db.categoriesDao.findBySystemKey('food_groceries'))!;
    final id = await repo.create(entry(category: food.id));
    final row = (await db.transactionsDao.findById(id))!;
    expect(row.profileId, 'p-1');
    expect(row.createdBy, 'p-1');
    expect(row.type, TxnType.expense);
    expect(row.amount, 15000);
    expect(row.method, PayMethod.jazzcash);
    expect(row.categoryId, food.id);
    expect(row.note, 'chai');
    expect(row.source, 'manual');
    expect(row.visibility, Visibility.private);
    expect(row.occurredOn, '2026-11-29');
    expect(row.occurredAt, now.toUtc());
    expect(row.deviceId, (await db.settingsDao.get()).installId);
    expect(await db.accountsDao.balanceOf('cash'), Money.minor(85000, Currency.pkr));
  });

  test('income raises the balance; a past day is pinned to noon on that day', () async {
    final id = await repo.create(
      entry(type: EntryType.income, amount: 500000, on: DateTime(2026, 11, 1)),
    );
    final row = (await db.transactionsDao.findById(id))!;
    expect(row.occurredOn, '2026-11-01');
    expect(row.occurredAt, DateTime(2026, 11, 1, 12).toUtc());
    expect(await db.accountsDao.balanceOf('cash'), Money.minor(600000, Currency.pkr));
  });

  test('undo removes it from the balance (soft delete)', () async {
    final id = await repo.create(entry());
    await repo.undoCreate(id);
    expect(await db.transactionsDao.findById(id), isNull);
    expect(await db.select(db.transactions).get(), hasLength(1));
    expect(await db.accountsDao.balanceOf('cash'), Money.minor(100000, Currency.pkr));
  });

  test('refuses another profile\'s account, a missing one, or the wrong currency', () async {
    await insertProfile(db, 'p-2');
    await insertAccount(db, 'theirs', owner: 'p-2');
    Matcher fails(EntrySaveError e) =>
        throwsA(isA<EntrySaveException>().having((x) => x.error, 'error', e));

    await expectLater(repo.create(entry(account: 'theirs')), fails(EntrySaveError.accountMissing));
    await expectLater(repo.create(entry(account: 'ghost')), fails(EntrySaveError.accountMissing));
    await expectLater(
      repo.create(entry(currency: Currency.usd)),
      fails(EntrySaveError.currencyMismatch),
    );
    await db.settingsDao.setCurrentProfile(null);
    await expectLater(repo.create(entry()), fails(EntrySaveError.notSignedIn));
    expect(await db.select(db.transactions).get(), isEmpty);
  });

  group('transfers (TXN-03)', () {
    setUp(() async {
      await insertAccount(db, 'bank', opening: 1000000);
    });

    test('move money, keep the total, and are neither income nor expense', () async {
      final before = await db.accountsDao.watchTotals('p-1').first;
      final id = await repo.create(
        entry(type: EntryType.transfer, account: 'bank', to: 'cash', amount: 500000),
      );
      final row = (await db.transactionsDao.findById(id))!;
      expect((row.type, row.accountId, row.toAccountId), (TxnType.transfer, 'bank', 'cash'));
      expect(await db.accountsDao.balanceOf('bank'), Money.minor(500000, Currency.pkr));
      expect(await db.accountsDao.balanceOf('cash'), Money.minor(600000, Currency.pkr));
      expect(await db.accountsDao.watchTotals('p-1').first, before);

      final totals = await db.transactionsDao.periodTotals(
        'p-1',
        from: '2026-11-01',
        to: '2026-11-30',
      );
      expect((totals.income.minor, totals.expense.minor), (0, 0));
    });

    test("refuse another profile's target, the same account, or another currency", () async {
      await insertProfile(db, 'p-2');
      await insertAccount(db, 'theirs', owner: 'p-2');
      await insertAccount(db, 'usd', currency: 'USD');
      Matcher fails(EntrySaveError e) =>
          throwsA(isA<EntrySaveException>().having((x) => x.error, 'error', e));

      await expectLater(
        repo.create(entry(type: EntryType.transfer, to: 'theirs')),
        fails(EntrySaveError.accountMissing),
      );
      await expectLater(
        repo.create(entry(type: EntryType.transfer, to: 'cash')),
        fails(EntrySaveError.accountMissing),
      );
      await expectLater(
        repo.create(entry(type: EntryType.transfer, to: 'usd')),
        fails(EntrySaveError.transferCurrencyDiffers),
      );
      expect(await db.select(db.transactions).get(), isEmpty);
    });
  });

  group('edit, delete, tags (TXN-05, TXN-06)', () {
    EntryInput tagged(List<String> tags, {int amount = 15000, String? who}) => EntryInput(
      type: EntryType.expense,
      amount: Money.minor(amount, Currency.pkr),
      accountId: 'cash',
      method: PayMethod.cash,
      purpose: PurposeType.spend,
      occurredOn: DateTime(2026, 11, 29),
      counterparty: who,
      tags: tags,
    );

    test('create saves tags and who/where with the entry', () async {
      final id = await repo.create(tagged(['eid', 'family'], who: 'Imtiaz'));
      final stored = (await repo.load(id))!;
      expect(stored.tags, ['eid', 'family']);
      expect(stored.row.counterparty, 'Imtiaz');
      final tagRows = await db.select(db.transactionTags).get();
      expect(tagRows.every((t) => t.profileId == 'p-1' && t.transactionId == id), isTrue);
    });

    test('update bumps version, keeps the time on the same day, replaces tags', () async {
      final id = await repo.create(tagged(['eid', 'family']));
      final before = (await repo.load(id))!.row;
      await repo.update(id, tagged(['family', 'gifts'], amount: 20000));
      final after = (await repo.load(id))!;
      expect(after.row.amount, 20000);
      expect(after.row.version, before.version + 1);
      expect(after.row.occurredAt, before.occurredAt);
      expect(after.tags, ['family', 'gifts']);
      // "eid" was soft-deleted, "family" untouched, "gifts" added.
      final all = await db.select(db.transactionTags).get();
      expect(all, hasLength(3));
      expect(all.singleWhere((t) => t.tag == 'eid').deletedAt, isNotNull);
      expect(all.singleWhere((t) => t.tag == 'family').version, 1);
      expect(await db.accountsDao.balanceOf('cash'), Money.minor(80000, Currency.pkr));
    });

    test('a removed tag can be added again', () async {
      final id = await repo.create(tagged(['eid']));
      await repo.update(id, tagged([]));
      await repo.update(id, tagged(['eid']));
      expect((await repo.load(id))!.tags, ['eid']);
    });

    test('delete and restore change the balance; a deleted entry cannot be edited', () async {
      final id = await repo.create(tagged([]));
      expect(await repo.delete(id), isTrue);
      expect(await db.accountsDao.balanceOf('cash'), Money.minor(100000, Currency.pkr));
      await expectLater(
        repo.update(id, tagged([])),
        throwsA(isA<EntrySaveException>().having((e) => e.error, 'error', EntrySaveError.notFound)),
      );
      expect(await repo.restore(id), isTrue);
      expect(await db.accountsDao.balanceOf('cash'), Money.minor(85000, Currency.pkr));
    });
  });
}
