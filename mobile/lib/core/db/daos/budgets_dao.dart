import 'package:drift/drift.dart';
import 'package:meta/meta.dart';

import '../app_database.dart';
import '../tables/budgets.dart';
import '../tables/transactions.dart';

part 'budgets_dao.g.dart';

/// A budget in force for a month and what has been spent against it.
@immutable
class BudgetUsage {
  const BudgetUsage(this.budget, this.spentMinor);

  final BudgetRow budget;

  /// Expenses in the month: in the budget's category, or for the total budget all
  /// expenses except money marked "saved" (putting money aside isn't overspending).
  final int spentMinor;
}

@DriftAccessor(tables: [Budgets, Transactions])
class BudgetsDao extends DatabaseAccessor<AppDatabase> with _$BudgetsDaoMixin {
  BudgetsDao(super.attachedDatabase);

  /// Budgets in force for the month starting [monthStart] (`YYYY-MM-01`, ending [monthEnd])
  /// with their spending, total first then by category. Expenses in other currencies than
  /// [currency] are not counted. Recomputed on every change.
  Stream<List<BudgetUsage>> watchMonth(
    String profileId, {
    required String monthStart,
    required String monthEnd,
    required String currency,
  }) => _month(profileId, monthStart, monthEnd, currency).watch();

  Future<List<BudgetUsage>> month(
    String profileId, {
    required String monthStart,
    required String monthEnd,
    required String currency,
  }) => _month(profileId, monthStart, monthEnd, currency).get();

  Selectable<BudgetUsage> _month(String profileId, String start, String end, String currency) =>
      customSelect(
        '''
SELECT b.*, (
  SELECT COALESCE(SUM(t.amount), 0) FROM transactions t
  WHERE t.profile_id = b.profile_id AND t.deleted_at IS NULL AND t.type = 'expense'
    AND t.currency = ?3 AND t.occurred_on BETWEEN ?2 AND ?4
    AND (CASE WHEN b.category_id IS NULL THEN t.purpose <> 'save'
              ELSE t.category_id = b.category_id END)
) AS spent
FROM budgets b
WHERE b.profile_id = ?1 AND b.deleted_at IS NULL AND b.period_start <= ?2 AND b.amount > 0
  AND b.period_start = (
    SELECT MAX(b2.period_start) FROM budgets b2
    WHERE b2.profile_id = b.profile_id AND b2.deleted_at IS NULL AND b2.period_start <= ?2
      AND COALESCE(b2.category_id, '') = COALESCE(b.category_id, ''))
ORDER BY b.category_id IS NOT NULL, b.created_at, b.id''',
        variables: [
          Variable.withString(profileId),
          Variable.withString(start),
          Variable.withString(currency),
          Variable.withString(end),
        ],
        readsFrom: {budgets, transactions},
      ).map((row) => BudgetUsage(budgets.map(row.data), row.read<int>('spent')));

  /// Sets the budget for [categoryId] (null = total) from [periodStart] onwards. Updates the
  /// row for that month if there is one (bumping `version`), else inserts one.
  Future<void> setFrom({
    required String profileId,
    required String? categoryId,
    required String periodStart,
    required int amount,
    required DateTime at,
    required String Function() newId,
    String? deviceId,
  }) => transaction(() async {
    final existing =
        await (select(budgets)..where(
              (b) =>
                  b.profileId.equals(profileId) &
                  b.deletedAt.isNull() &
                  b.periodStart.equals(periodStart) &
                  (categoryId == null ? b.categoryId.isNull() : b.categoryId.equals(categoryId)),
            ))
            .getSingleOrNull();
    final utc = at.toUtc();
    if (existing != null) {
      await (update(budgets)..where((b) => b.id.equals(existing.id))).write(
        BudgetsCompanion(
          amount: Value(amount),
          updatedAt: Value(utc),
          version: Value(existing.version + 1),
          deviceId: Value(deviceId),
        ),
      );
      return;
    }
    await into(budgets).insert(
      BudgetsCompanion.insert(
        id: newId(),
        profileId: profileId,
        categoryId: Value(categoryId),
        periodStart: periodStart,
        amount: amount,
        createdAt: utc,
        updatedAt: utc,
        deviceId: Value(deviceId),
      ),
    );
  });
}
