import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/db_providers.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_formatter.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/domain/accounts_providers.dart';
import '../../categories/presentation/category_label.dart';
import '../../transactions/domain/entry_search.dart';
import '../domain/budget_status.dart';

/// After saving an expense on [day] in [categoryId] (BUD-02): a one-line warning when the
/// category's or the month's total budget is now at 80% or more, else null. Never blocks
/// saving; the caller adds it to the "saved" message.
Future<String?> budgetWarningAfterSave(
  WidgetRef ref,
  AppLocalizations l10n,
  MoneyFormatter fmt, {
  required String? categoryId,
  required DateTime day,
}) async {
  // Read everything from ref now: the screen may close while the queries run.
  final profileId = ref.read(currentProfileIdProvider);
  final budgets = ref.read(budgetsDaoProvider);
  final categories = ref.read(categoriesDaoProvider);
  final profiles = ref.read(profilesDaoProvider);
  if (profileId == null) return null;
  final profile = await profiles.findById(profileId);
  final currency = Currency.tryFromCode(profile?.currency ?? 'PKR') ?? Currency.pkr;
  final month = monthRange(day);
  final usage = await budgets.month(
    profileId,
    monthStart: month.from,
    monthEnd: month.to,
    currency: currency.code,
  );

  BudgetStatus? statusFor(String? id) {
    final u = usage.where((u) => u.budget.categoryId == id).firstOrNull;
    return u == null
        ? null
        : BudgetStatus.of(
            Money.minor(u.spentMinor, currency),
            Money.minor(u.budget.amount, currency),
          );
  }

  final worst = worstAfterSave(
    category: categoryId == null ? null : statusFor(categoryId),
    total: statusFor(null),
  );
  if (worst == null) return null;
  final String name;
  if (worst.isTotal) {
    name = l10n.budgetsTotalName;
  } else {
    final category = await categories.findById(categoryId!);
    name = category == null ? '' : categoryLabel(l10n, category);
  }
  final s = worst.status;
  return s.level == BudgetLevel.over
      ? l10n.budgetOverMessage(name, fmt.format(s.overBy, hideZeroFraction: true))
      : l10n.budgetNearMessage(name, s.percent);
}

/// The "saved" message, with the budget warning on a second line when there is one.
String savedWithWarning(String saved, String? warning) =>
    warning == null ? saved : '$saved\n$warning';
