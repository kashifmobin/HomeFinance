import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/daos/insights_dao.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/insights/domain/insights_period.dart';
import 'package:home_ledger/features/insights/presentation/insights_screen.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../core/db/test_database.dart';

const food = '00000000-0000-4000-8000-000000000101';
const charity = '00000000-0000-4000-8000-000000000112';

void main() {
  group('InsightsPeriod', () {
    test('month, quarter, year and Monday weeks', () {
      final d = DateTime(2026, 11, 29); // a Sunday
      expect(InsightsPeriod.containing(InsightsSpan.week, d).from, '2026-11-23');
      expect(InsightsPeriod.containing(InsightsSpan.week, d).to, '2026-11-29');
      expect(InsightsPeriod.containing(InsightsSpan.month, d).to, '2026-11-30');
      final q = InsightsPeriod.containing(InsightsSpan.quarter, d);
      expect((q.from, q.to), ('2026-10-01', '2026-12-31'));
      expect(InsightsPeriod.containing(InsightsSpan.year, d).to, '2026-12-31');
    });

    test('previous and next, across a year end and February', () {
      final jan = InsightsPeriod.containing(InsightsSpan.month, DateTime(2027, 1, 15));
      expect(jan.previous.from, '2026-12-01');
      expect(jan.next.to, '2027-02-28');
      expect(
        InsightsPeriod.containing(InsightsSpan.quarter, DateTime(2026, 2, 1)).previous.from,
        '2025-10-01',
      );
    });

    test('buckets: 7 days, 7-day blocks of a month, months of a quarter', () {
      final d = DateTime(2026, 11, 10);
      expect(InsightsPeriod.containing(InsightsSpan.week, d).buckets, hasLength(7));
      final month = InsightsPeriod.containing(InsightsSpan.month, d).buckets;
      expect(month, hasLength(5)); // 1-7, 8-14, 15-21, 22-28, 29-30
      expect(month.last.first.day, 29);
      expect(month.last.endExclusive, DateTime(2026, 12));
      expect(InsightsPeriod.containing(InsightsSpan.quarter, d).buckets, hasLength(3));
      expect(InsightsPeriod.containing(InsightsSpan.year, d).buckets, hasLength(12));
    });

    test('bucketTotals sums days into their bucket', () {
      final p = InsightsPeriod.containing(InsightsSpan.month, DateTime(2026, 11, 1));
      expect(
        bucketTotals(p, {'2026-11-01': 5, '2026-11-07': 5, '2026-11-08': 1, '2026-11-30': 9}),
        [10, 1, 0, 0, 9],
      );
    });
  });

  test('percentOf rounds half up with integers', () {
    expect(percentOf(1, 3), 33);
    expect(percentOf(2, 3), 67);
    expect(percentOf(1, 2), 50);
    expect(percentOf(5, 0), 0);
  });

  group('InsightsDao', () {
    late AppDatabase db;
    Future<List<GroupTotal>> run(Selectable<GroupTotal> q) => q.get();

    setUp(() async {
      db = openTestDatabase();
      await insertProfile(db, 'p-1');
      await insertAccount(db, 'cash');
      await insertAccount(db, 'bank');
      Future<void> add(
        int amount, {
        TxnType type = TxnType.expense,
        String? category,
        String on = '2026-11-10',
        PurposeType purpose = PurposeType.spend,
        PayMethod method = PayMethod.cash,
        String? label,
        String? note,
        String? who,
        String? to,
        String account = 'cash',
      }) async {
        final id = await insertTxn(
          db,
          type: type,
          account: account,
          to: to,
          amount: amount,
          category: category,
          on: on,
        );
        await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
          TransactionsCompanion(
            purpose: Value(purpose),
            method: Value(method),
            methodLabel: Value(label),
            note: Value(note),
            counterparty: Value(who),
          ),
        );
      }

      await add(42000, category: food, note: 'grocery', who: 'Imtiaz');
      await add(15000, note: 'Chai');
      await add(15000, note: 'chai ', method: PayMethod.jazzcash);
      await add(
        50000,
        category: charity,
        purpose: PurposeType.give,
        method: PayMethod.other,
        label: 'Meezan app',
      );
      await add(100000, purpose: PurposeType.save);
      await add(800000, type: TxnType.income, account: 'bank');
      await add(99999, type: TxnType.transfer, account: 'bank', to: 'cash');
      await add(-777, type: TxnType.adjustment);
      await add(99999, on: '2026-10-31', category: food); // outside
    });
    tearDown(() => db.close());

    const range = ('p-1', 'PKR', '2026-11-01', '2026-11-30');

    test('by category: expenses only, largest first, uncategorised as null', () async {
      final r = await run(db.insightsDao.byCategory(range.$1, range.$2, range.$3, range.$4));
      expect(
        [for (final g in r) (g.key, g.minor, g.count)],
        [(null, 130000, 3), (charity, 50000, 1), (food, 42000, 1)],
      );
    });

    test('spent / saved / given', () async {
      final r = await run(db.insightsDao.byPurpose(range.$1, range.$2, range.$3, range.$4));
      expect({for (final g in r) g.key: g.minor}, {'spend': 72000, 'save': 100000, 'give': 50000});
    });

    test('by method, own method names separately', () async {
      final r = await run(db.insightsDao.byMethod(range.$1, range.$2, range.$3, range.$4));
      expect(
        {for (final g in r) g.key: g.minor},
        {'cash': 157000, 'label:Meezan app': 50000, 'jazzcash': 15000},
      );
    });

    test('top places: who/where first, else the note, case-blind', () async {
      final byAmount = await run(
        db.insightsDao.topPlaces(range.$1, range.$2, range.$3, range.$4, byCount: false),
      );
      expect([for (final g in byAmount) (g.minor, g.count)], [(42000, 1), (30000, 2)]);
      expect(byAmount.first.key, 'Imtiaz');
      final byCount = await run(
        db.insightsDao.topPlaces(range.$1, range.$2, range.$3, range.$4, byCount: true),
      );
      expect(byCount.first.count, 2);
    });

    test('daily income and expense; no transfers or adjustments', () async {
      final r = await db.insightsDao.daily(range.$1, range.$2, range.$3, range.$4).get();
      expect(
        {for (final x in r) x.type: x.minor},
        {TxnType.expense: 222000, TxnType.income: 800000},
      );
    });
  });
}
