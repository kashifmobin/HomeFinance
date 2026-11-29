import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/daos/budgets_dao.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/db/tables/ledger_enums.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_formatter.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/domain/accounts_providers.dart';
import '../../categories/presentation/category_label.dart';
import '../../transactions/presentation/option_sheet.dart';
import '../data/budgets_repository.dart';
import '../domain/budget_status.dart';
import '../domain/budgets_providers.dart';

/// This month's budgets (BUD-01): the month total and per-category limits, each with a
/// progress bar in three states (under 80%, 80–100%, over). Reads Drift only.
class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final currency = ref.watch(profileCurrencyProvider).value ?? Currency.pkr;
    final usage = ref.watch(thisMonthBudgetsProvider);
    final month = DateFormat.yMMMM(locale == 'ur' ? 'ur_PK' : 'en_PK').format(DateTime.now());

    return Scaffold(
      appBar: AppBar(title: Text(l10n.budgetsTitle)),
      body: SafeArea(
        child: switch (usage) {
          AsyncData(:final value) when value.isEmpty => _Empty(currency: currency),
          AsyncData(:final value) => _List(usage: value, currency: currency, month: month),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }
}

class _Empty extends ConsumerWidget {
  const _Empty({required this.currency});

  final Currency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(AppSpace.gutterMobile),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.budgetsEmptyTitle, style: text.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: AppSpace.s2),
            Text(
              l10n.budgetsEmptyBody,
              style: text.bodyLarge?.copyWith(color: colors.inkMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.s6),
            FilledButton(
              onPressed: () => editBudget(
                context,
                ref,
                categoryId: null,
                title: l10n.budgetsTotalName,
                currency: currency,
              ),
              child: Text(l10n.budgetsSetTotal),
            ),
          ],
        ),
      ),
    );
  }
}

class _List extends ConsumerWidget {
  const _List({required this.usage, required this.currency, required this.month});

  final List<BudgetUsage> usage;
  final Currency currency;
  final String month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final total = usage.where((u) => u.budget.categoryId == null).firstOrNull;
    final byCategory = usage.where((u) => u.budget.categoryId != null).toList();

    return ListView(
      padding: const EdgeInsetsDirectional.all(AppSpace.gutterMobile),
      children: [
        Semantics(header: true, child: Text(month, style: text.titleLarge)),
        const SizedBox(height: AppSpace.s4),
        if (total != null)
          _BudgetCard(
            usage: total,
            name: l10n.budgetsTotalName,
            note: l10n.budgetsTotalHelp,
            currency: currency,
          )
        else
          OutlinedButton.icon(
            onPressed: () => editBudget(
              context,
              ref,
              categoryId: null,
              title: l10n.budgetsTotalName,
              currency: currency,
            ),
            icon: const Icon(Icons.add),
            label: Text(l10n.budgetsSetTotal),
          ),
        const SizedBox(height: AppSpace.s6),
        Semantics(
          header: true,
          child: Text(
            l10n.budgetsByCategory,
            style: text.titleSmall?.copyWith(color: colors.inkMuted),
          ),
        ),
        const SizedBox(height: AppSpace.s2),
        for (final u in byCategory) ...[
          Consumer(
            builder: (context, ref, _) {
              final category = ref.watch(_categoryProvider(u.budget.categoryId!)).value;
              return _BudgetCard(
                usage: u,
                name: category == null ? '' : categoryLabel(l10n, category),
                currency: currency,
              );
            },
          ),
          const SizedBox(height: AppSpace.s2),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => _addCategoryBudget(
              context,
              ref,
              taken: {for (final u in byCategory) u.budget.categoryId!},
              currency: currency,
            ),
            icon: const Icon(Icons.add),
            label: Text(l10n.budgetsAddCategory),
          ),
        ),
      ],
    );
  }

  Future<void> _addCategoryBudget(
    BuildContext context,
    WidgetRef ref, {
    required Set<String> taken,
    required Currency currency,
  }) async {
    final l10n = AppLocalizations.of(context);
    final profileId = ref.read(currentProfileIdProvider);
    if (profileId == null) return;
    final categories =
        (await ref.read(categoriesDaoProvider).watchPickable(profileId, CategoryKind.expense).first)
            .where((c) => !taken.contains(c.id))
            .toList();
    if (!context.mounted) return;
    final picked = await showOptionSheet<String>(context, [
      for (final c in categories) (c.id, null, categoryLabel(l10n, c)),
    ], null);
    if (picked == null || !context.mounted) return;
    final category = categories.firstWhere((c) => c.id == picked);
    await editBudget(
      context,
      ref,
      categoryId: picked,
      title: categoryLabel(l10n, category),
      currency: currency,
    );
  }
}

final _categoryProvider = FutureProvider.autoDispose.family<CategoryRow?, String>(
  (ref, id) => ref.watch(categoriesDaoProvider).findById(id),
);

class _BudgetCard extends ConsumerWidget {
  const _BudgetCard({required this.usage, required this.name, required this.currency, this.note});

  final BudgetUsage usage;
  final String name;
  final String? note;
  final Currency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final fmt = MoneyFormatter(Localizations.localeOf(context).languageCode);
    final s = BudgetStatus.of(
      Money.minor(usage.spentMinor, currency),
      Money.minor(usage.budget.amount, currency),
    );
    String m(Money x) => fmt.format(x, hideZeroFraction: true);
    final statusText = switch (s.level) {
      BudgetLevel.ok => l10n.budgetsLeft(m(s.left)),
      BudgetLevel.near => l10n.budgetsNear(s.percent, m(s.left)),
      BudgetLevel.over => l10n.budgetsOver(m(s.overBy)),
    };
    final barColor = switch (s.level) {
      BudgetLevel.ok => colors.accent,
      BudgetLevel.near => colors.ink,
      BudgetLevel.over => colors.danger,
    };
    final statusColor = s.level == BudgetLevel.over ? colors.danger : colors.inkMuted;

    return Semantics(
      button: true,
      label: l10n.budgetsCardSemantics(name, m(s.spent), m(s.limit), statusText),
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: colors.border),
        ),
        child: InkWell(
          onTap: () => editBudget(
            context,
            ref,
            categoryId: usage.budget.categoryId,
            title: name,
            currency: currency,
            current: Money.minor(usage.budget.amount, currency),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppSpace.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  overflowAlignment: OverflowBarAlignment.start,
                  spacing: AppSpace.s4,
                  children: [
                    Text(name, style: text.titleMedium),
                    Text(
                      l10n.budgetsSpentOf(m(s.spent), m(s.limit)),
                      style: text.bodyMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s2),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: LinearProgressIndicator(
                    value: s.barFraction,
                    minHeight: 8,
                    color: barColor,
                    backgroundColor: colors.surfaceSunken,
                  ),
                ),
                const SizedBox(height: AppSpace.s2),
                Row(
                  children: [
                    if (s.level != BudgetLevel.ok) ...[
                      Icon(Icons.warning_amber_rounded, size: 18, color: statusColor),
                      const SizedBox(width: AppSpace.s1),
                    ],
                    Expanded(
                      child: Text(statusText, style: text.bodySmall?.copyWith(color: statusColor)),
                    ),
                  ],
                ),
                if (note != null) ...[
                  const SizedBox(height: AppSpace.s1),
                  Text(note!, style: text.bodySmall?.copyWith(color: colors.inkMuted)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sets, changes or removes a budget from this month on.
Future<void> editBudget(
  BuildContext context,
  WidgetRef ref, {
  required String? categoryId,
  required String title,
  required Currency currency,
  Money? current,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final result = await showModalBottomSheet<({Money? amount})>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _AmountSheet(title: title, currency: currency, current: current),
  );
  if (result == null) return;
  final repo = ref.read(budgetsRepositoryProvider);
  final amount = result.amount;
  if (amount == null) {
    await repo.remove(categoryId);
    messenger.showSnackBar(SnackBar(content: Text(l10n.budgetsRemoved)));
  } else {
    await repo.set(categoryId, amount);
    messenger.showSnackBar(SnackBar(content: Text(l10n.budgetsSaved)));
  }
}

class _AmountSheet extends StatefulWidget {
  const _AmountSheet({required this.title, required this.currency, this.current});

  final String title;
  final Currency currency;
  final Money? current;

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  late final _amount = TextEditingController(
    text: widget.current == null ? '' : MoneyFormatter.plain(widget.current!),
  );
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    final l10n = AppLocalizations.of(context);
    final m = Money.tryParse(_amount.text, widget.currency);
    if (m == null) {
      setState(() => _error = l10n.accountErrorAmount);
    } else if (!m.isPositive) {
      setState(() => _error = l10n.entryErrorAmountNotPositive);
    } else {
      Navigator.of(context).pop((amount: m));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: AppSpace.gutterMobile,
        end: AppSpace.gutterMobile,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpace.s4,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: text.titleLarge),
            const SizedBox(height: AppSpace.s4),
            TextField(
              controller: _amount,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: l10n.budgetsAmountLabel,
                prefixText: '${MoneyFormatter.symbolFor(widget.currency)} ',
                helperText: l10n.budgetsAmountHelp,
                helperMaxLines: 3,
                errorText: _error,
              ),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: AppSpace.s6),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSize.minTapTarget),
              ),
              child: Text(l10n.budgetsSave),
            ),
            if (widget.current != null) ...[
              const SizedBox(height: AppSpace.s2),
              TextButton(
                onPressed: () => Navigator.of(context).pop((amount: null)),
                child: Text(l10n.budgetsRemove),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
