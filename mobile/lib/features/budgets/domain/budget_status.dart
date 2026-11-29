import 'package:meta/meta.dart';

import '../../../core/money/money.dart';

/// Budget states (BUD-01), ported from the prototype: under 80%, 80–100% ("near"), over.
enum BudgetLevel { ok, near, over }

/// How a budget stands. All integer maths on minor units; no `double`.
@immutable
class BudgetStatus {
  const BudgetStatus._(this.spent, this.limit, this.level);

  factory BudgetStatus.of(Money spent, Money limit) {
    if (!limit.isPositive) throw ArgumentError.value(limit, 'limit', 'must be above zero');
    final level = spent > limit
        ? BudgetLevel.over
        : spent.minor * 100 >= limit.minor * 80
        ? BudgetLevel.near
        : BudgetLevel.ok;
    return BudgetStatus._(spent, limit, level);
  }

  final Money spent;
  final Money limit;
  final BudgetLevel level;

  /// Whole percent used, rounded half up (85.5% → 86). For display only.
  int get percent => (spent.minor * 200 + limit.minor) ~/ (limit.minor * 2);

  /// What is left (zero or more).
  Money get left => spent >= limit ? Money.zero(limit.currency) : limit - spent;

  /// How much over (zero or more).
  Money get overBy => spent > limit ? spent - limit : Money.zero(limit.currency);

  /// 0.0–1.0 for the progress bar only (UI edge; never used for money).
  double get barFraction => spent >= limit ? 1 : spent.minor / limit.minor;
}

/// What to tell the person after saving an expense (BUD-02): the worse of the category
/// budget and the month's total budget, or null when both are fine.
({BudgetStatus status, bool isTotal})? worstAfterSave({
  BudgetStatus? category,
  BudgetStatus? total,
}) {
  final checks =
      [
        if (category != null) (status: category, isTotal: false),
        if (total != null) (status: total, isTotal: true),
      ]..sort((a, b) {
        final byLevel = b.status.level.index.compareTo(a.status.level.index);
        return byLevel != 0 ? byLevel : b.status.percent.compareTo(a.status.percent);
      });
  final worst = checks.firstOrNull;
  return worst == null || worst.status.level == BudgetLevel.ok ? null : worst;
}
