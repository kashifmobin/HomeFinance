import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/daos/accounts_dao.dart';
import '../../../core/db/daos/budgets_dao.dart';
import '../../../core/db/daos/transaction_query.dart';
import '../../../core/db/daos/transactions_dao.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/db/tables/ledger_enums.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_formatter.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/domain/accounts_providers.dart';
import '../../budgets/domain/budget_status.dart';
import '../../budgets/domain/budgets_providers.dart';
import '../../transactions/domain/entry_search.dart';
import '../../transactions/presentation/activity_screen.dart';

/// This month's money in and out (transfers and adjustments are neither), live.
final _thisMonthTotalsProvider = StreamProvider.autoDispose<PeriodTotals?>((ref) {
  final profileId = ref.watch(currentProfileIdProvider);
  if (profileId == null) return Stream.value(null);
  final currency = ref.watch(profileCurrencyProvider).value ?? Currency.pkr;
  final m = monthRange(DateTime.now());
  return ref
      .watch(transactionsDaoProvider)
      .watchPeriodTotals(profileId, from: m.from, to: m.to, currency: currency);
});

final _latestProvider = StreamProvider.autoDispose<List<TransactionRow>>((ref) {
  final profileId = ref.watch(currentProfileIdProvider);
  if (profileId == null) return Stream.value(const []);
  return ref.watch(transactionsDaoProvider).watchRecent(profileId, limit: 5);
});

/// Home (DASH-01): total balance, this month in and out, budget status, latest entries.
/// Everything is read from Drift and updates live. Bills and goals join in Phase 2.
class HomeDashboard extends ConsumerWidget {
  const HomeDashboard({super.key, required this.balances});

  final List<AccountBalance> balances;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).languageCode;
    final fmt = MoneyFormatter(locale);
    String m(Money x, {bool plus = false}) => fmt.format(x, hideZeroFraction: true, showPlus: plus);

    final totals = sumBalances(balances).values.toList();
    final month = ref.watch(_thisMonthTotalsProvider).value;
    final budgets = ref.watch(thisMonthBudgetsProvider).value ?? const <BudgetUsage>[];
    final currency = ref.watch(profileCurrencyProvider).value ?? Currency.pkr;
    final latest = ref.watch(_latestProvider).value ?? const <TransactionRow>[];
    final accounts = {for (final b in balances) b.account.id: b.account};
    final categories = ref.watch(visibleCategoriesProvider).value ?? const <String, CategoryRow>{};
    final monthName = DateFormat.MMMM(locale == 'ur' ? 'ur_PK' : 'en_PK').format(DateTime.now());

    return ListView(
      padding: const EdgeInsetsDirectional.only(top: AppSpace.s4, bottom: 96),
      children: [
        // The total is the point of Home: large and plain. Tap for the accounts.
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.gutterMobile),
          child: Semantics(
            button: true,
            hint: l10n.homeOpenAccounts,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: () => context.push(AppRoutes.accounts),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSize.minTapTarget),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.accountsTotalLabel,
                      style: text.bodyMedium?.copyWith(color: colors.inkMuted),
                    ),
                    for (final t in totals)
                      Text(
                        m(t),
                        style: text.displaySmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: t.isNegative ? colors.danger : colors.ink,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        _Section(
          title: monthName,
          child: Wrap(
            spacing: AppSpace.s10,
            runSpacing: AppSpace.s4,
            children: [
              _Figure(
                label: l10n.homeMoneyIn,
                value: month == null ? '' : m(month.income, plus: true),
                onTap: () => _openMonth(context, ref, TxnType.income),
              ),
              _Figure(
                label: l10n.homeMoneyOut,
                value: month == null ? '' : m(month.expense),
                onTap: () => _openMonth(context, ref, TxnType.expense),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        _Section(
          title: l10n.budgetsTitle,
          onTap: () => context.push(AppRoutes.budgets),
          child: _BudgetSummary(budgets: budgets, currency: currency, fmt: fmt),
        ),
        const SizedBox(height: AppSpace.s6),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.gutterMobile),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(l10n.homeRecent, style: text.titleMedium),
                ),
              ),
              if (latest.isNotEmpty)
                TextButton(
                  onPressed: () => context.push(AppRoutes.activity),
                  child: Text(l10n.homeSeeAll),
                ),
            ],
          ),
        ),
        if (latest.isEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.gutterMobile,
              vertical: AppSpace.s2,
            ),
            child: Text(
              l10n.homeEmptyBody,
              style: text.bodyMedium?.copyWith(color: colors.inkMuted),
            ),
          )
        else
          for (final e in latest)
            EntryListRow(entry: e, accounts: accounts, categories: categories, fmt: fmt),
      ],
    );
  }
}

/// Opens Activity filtered to this month's income or expenses, so the figure on Home can be
/// checked entry by entry.
void _openMonth(BuildContext context, WidgetRef ref, TxnType type) {
  final m = monthRange(DateTime.now());
  ref
      .read(entryQueryProvider.notifier)
      .setFilters(TransactionQuery(from: m.from, to: m.to, types: {type}));
  context.push(AppRoutes.activity);
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.onTap});

  final String title;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final body = Padding(
      padding: const EdgeInsetsDirectional.all(AppSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: text.titleSmall?.copyWith(color: colors.inkMuted)),
          ),
          const SizedBox(height: AppSpace.s2),
          child,
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.gutterMobile),
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: colors.border),
        ),
        child: onTap == null ? body : InkWell(onTap: onTap, child: body),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '$label $value',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.minTapTarget, minWidth: 96),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpace.s1),
            child: _figureColumn(colors, text),
          ),
        ),
      ),
    );
  }

  Widget _figureColumn(AppColors colors, TextTheme text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: text.bodySmall?.copyWith(color: colors.inkMuted)),
        Text(
          value,
          style: text.titleLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
  }
}

class _BudgetSummary extends StatelessWidget {
  const _BudgetSummary({required this.budgets, required this.currency, required this.fmt});

  final List<BudgetUsage> budgets;
  final Currency currency;
  final MoneyFormatter fmt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    BudgetStatus status(BudgetUsage u) => BudgetStatus.of(
      Money.minor(u.spentMinor, currency),
      Money.minor(u.budget.amount, currency),
    );
    String m(Money x) => fmt.format(x, hideZeroFraction: true);

    final total = budgets.where((u) => u.budget.categoryId == null).firstOrNull;
    final alerts = budgets
        .where((u) => u.budget.categoryId != null && status(u).level != BudgetLevel.ok)
        .length;
    if (budgets.isEmpty) {
      return Text(l10n.homeBudgetNone, style: text.bodyMedium?.copyWith(color: colors.inkMuted));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (total != null) ...[
          () {
            final s = status(total);
            final color = switch (s.level) {
              BudgetLevel.ok => colors.accent,
              BudgetLevel.near => colors.ink,
              BudgetLevel.over => colors.danger,
            };
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.budgetsSpentOf(m(s.spent), m(s.limit)), style: text.bodyLarge),
                const SizedBox(height: AppSpace.s2),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: LinearProgressIndicator(
                    value: s.barFraction,
                    minHeight: 8,
                    color: color,
                    backgroundColor: colors.surfaceSunken,
                  ),
                ),
                const SizedBox(height: AppSpace.s1),
                Text(
                  switch (s.level) {
                    BudgetLevel.ok => l10n.budgetsLeft(m(s.left)),
                    BudgetLevel.near => l10n.budgetsNear(s.percent, m(s.left)),
                    BudgetLevel.over => l10n.budgetsOver(m(s.overBy)),
                  },
                  style: text.bodySmall?.copyWith(
                    color: s.level == BudgetLevel.over ? colors.danger : colors.inkMuted,
                  ),
                ),
              ],
            );
          }(),
        ],
        if (alerts > 0) ...[
          const SizedBox(height: AppSpace.s2),
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, size: 18, color: colors.ink),
              const SizedBox(width: AppSpace.s1),
              Expanded(child: Text(l10n.homeBudgetAlerts(alerts), style: text.bodyMedium)),
            ],
          ),
        ],
      ],
    );
  }
}
