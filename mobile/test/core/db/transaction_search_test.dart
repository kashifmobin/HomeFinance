import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/daos/transaction_query.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';

import 'ledger_fixtures.dart';
import 'test_database.dart';

const food = '00000000-0000-4000-8000-000000000101';
const eatingOut = '00000000-0000-4000-8000-000000000102';

void main() {
  late AppDatabase db;

  Future<List<String>> ids(TransactionQuery q) async => [
    for (final r in await db.transactionsDao.search('p-1', q)) r.id,
  ];

  Future<void> tag(String txn, String tag) => db.transactionsDao.replaceTags(
    txn,
    profileId: 'p-1',
    tags: [tag],
    at: fixtureTime,
    newId: () => 'tag-$txn-$tag',
  );

  setUp(() async {
    db = openTestDatabase();
    await insertProfile(db, 'p-1');
    await insertProfile(db, 'p-2');
    await insertAccount(db, 'cash');
    await insertAccount(db, 'bank');
    await insertAccount(db, 'theirs', owner: 'p-2');

    await insertTxn(
      db,
      id: 'chai',
      type: TxnType.expense,
      account: 'cash',
      amount: 15000,
      on: '2026-11-05',
      category: eatingOut,
    );
    await insertTxn(
      db,
      id: 'grocery',
      type: TxnType.expense,
      account: 'bank',
      amount: 420000,
      on: '2026-11-10',
      category: food,
    );
    await insertTxn(
      db,
      id: 'salary',
      type: TxnType.income,
      account: 'bank',
      amount: 8000000,
      on: '2026-11-01',
    );
    await insertTxn(
      db,
      id: 'atm',
      type: TxnType.transfer,
      account: 'bank',
      to: 'cash',
      amount: 500000,
      on: '2026-10-30',
    );
    await insertTxn(
      db,
      id: 'fix',
      type: TxnType.adjustment,
      account: 'cash',
      amount: -20000,
      on: '2026-11-12',
    );
    await insertTxn(
      db,
      id: 'gone',
      type: TxnType.expense,
      account: 'cash',
      amount: 100,
      on: '2026-11-12',
    );
    await insertTxn(
      db,
      id: 'other',
      type: TxnType.expense,
      account: 'theirs',
      amount: 100,
      profile: 'p-2',
      on: '2026-11-12',
    );
    await db.transactionsDao.softDelete('gone', at: fixtureTime);
    await (db.update(db.transactions)..where((t) => t.id.equals('chai'))).write(
      const TransactionsCompanion(
        note: Value('Chai with Ali 50% off'),
        method: Value(PayMethod.jazzcash),
      ),
    );
    await (db.update(db.transactions)..where((t) => t.id.equals('grocery'))).write(
      const TransactionsCompanion(counterparty: Value('Imtiaz Store')),
    );
    await tag('grocery', 'eid');
  });
  tearDown(() => db.close());

  test('no filters: only my live entries, newest first', () async {
    expect(await ids(const TransactionQuery()), ['fix', 'grocery', 'chai', 'salary', 'atm']);
  });

  test('date range is inclusive', () async {
    expect(await ids(const TransactionQuery(from: '2026-11-05', to: '2026-11-10')), [
      'grocery',
      'chai',
    ]);
  });

  test('type, account (either transfer leg), method', () async {
    expect(await ids(const TransactionQuery(types: {TxnType.income, TxnType.transfer})), [
      'salary',
      'atm',
    ]);
    expect(await ids(const TransactionQuery(accountIds: {'cash'})), ['fix', 'chai', 'atm']);
    expect(await ids(const TransactionQuery(methods: {PayMethod.jazzcash})), ['chai']);
  });

  test('category, with or without uncategorized', () async {
    expect(await ids(const TransactionQuery(categoryIds: {food})), ['grocery']);
    expect(await ids(const TransactionQuery(categoryIds: {food}, uncategorized: true)), [
      'fix',
      'grocery',
      'salary',
      'atm',
    ]);
  });

  test('amount bounds use the size of the amount', () async {
    expect(await ids(const TransactionQuery(minAmount: 15000, maxAmount: 420000)), [
      'fix',
      'grocery',
      'chai',
    ]);
  });

  test('text matches note, who/where and tags, case-insensitively; % is literal', () async {
    expect(await ids(const TransactionQuery(text: 'ALI')), ['chai']);
    expect(await ids(const TransactionQuery(text: 'imtiaz')), ['grocery']);
    expect(await ids(const TransactionQuery(text: 'ei')), ['grocery']);
    expect(await ids(const TransactionQuery(text: '50%')), ['chai']);
    expect(await ids(const TransactionQuery(text: '0%o')), isEmpty);
    expect(await ids(const TransactionQuery(text: 'x', textCategoryIds: {food})), ['grocery']);
  });

  test('exact tag, removed tags no longer match', () async {
    expect(await ids(const TransactionQuery(tag: 'eid')), ['grocery']);
    await db.transactionsDao.replaceTags(
      'grocery',
      profileId: 'p-1',
      tags: [],
      at: fixtureTime,
      newId: () => 'x',
    );
    expect(await ids(const TransactionQuery(tag: 'eid')), isEmpty);
  });

  test('filters combine with AND', () async {
    expect(
      await ids(
        const TransactionQuery(types: {TxnType.expense}, accountIds: {'bank'}, text: 'imtiaz'),
      ),
      ['grocery'],
    );
  });

  test('under 300 ms on 50k entries (TXN-09)', () async {
    final rows = <TransactionsCompanion>[];
    for (var i = 0; i < 50000; i++) {
      final day = DateTime.utc(2022, 1, 1).add(Duration(days: i % 1500));
      final on = day.toIso8601String().substring(0, 10);
      rows.add(
        TransactionsCompanion.insert(
          id: 'bulk-$i',
          profileId: 'p-1',
          type: i % 10 == 0 ? TxnType.income : TxnType.expense,
          accountId: i.isEven ? 'cash' : 'bank',
          amount: 100 + (i * 37) % 500000,
          occurredOn: on,
          occurredAt: day,
          method: Value(PayMethod.values[i % PayMethod.values.length]),
          categoryId: Value(i % 3 == 0 ? food : eatingOut),
          note: Value('note $i ${i % 7 == 0 ? 'chai' : 'other'}'),
          createdAt: day,
          updatedAt: day,
        ),
      );
    }
    await db.batch((b) => b.insertAll(db.transactions, rows));

    final queries = {
      'none': const TransactionQuery(),
      'date': const TransactionQuery(from: '2024-01-01', to: '2024-03-31'),
      'text': const TransactionQuery(text: 'chai'),
      'text miss': const TransactionQuery(text: 'nothing matches this'),
      'tag': const TransactionQuery(tag: 'eid'),
      'everything': const TransactionQuery(
        types: {TxnType.expense},
        accountIds: {'cash'},
        categoryIds: {food},
        methods: {PayMethod.cash, PayMethod.card},
        minAmount: 1000,
        maxAmount: 300000,
        text: 'note',
      ),
    };
    for (final MapEntry(:key, :value) in queries.entries) {
      await db.transactionsDao.search('p-1', value); // warm up
      final sw = Stopwatch()..start();
      await db.transactionsDao.search('p-1', value);
      sw.stop();
      expect(
        sw.elapsedMilliseconds,
        lessThan(300),
        reason: '$key took ${sw.elapsedMilliseconds} ms',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
}
