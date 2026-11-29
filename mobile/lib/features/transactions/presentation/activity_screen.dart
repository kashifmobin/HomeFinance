import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/daos/accounts_dao.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/db/tables/ledger_enums.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_formatter.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/domain/account_kind.dart';
import '../../accounts/domain/accounts_providers.dart';
import '../../accounts/presentation/account_icon.dart';
import '../../categories/presentation/category_label.dart';
import '../data/transactions_repository.dart';
import '../domain/entry_draft.dart';
import '../domain/entry_search.dart';
import 'filter_sheet.dart';
import 'option_sheet.dart';

/// Every category the profile can see, by id (archived ones too, for labelling history).
final visibleCategoriesProvider = StreamProvider.autoDispose<Map<String, CategoryRow>>((ref) {
  final profileId = ref.watch(currentProfileIdProvider);
  if (profileId == null) return Stream.value(const {});
  return ref
      .watch(categoriesDaoProvider)
      .watchVisible(profileId)
      .map((list) => {for (final c in list) c.id: c});
});

/// Entries grouped by day, with search and filters (TXN-05, TXN-06, TXN-09). Tap one to edit.
class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key, this.clock});

  /// For tests ("Today" / "Yesterday", month presets).
  final DateTime Function()? clock;

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  late final _search = TextEditingController(text: ref.read(entryQueryProvider).text);
  Timer? _debounce;

  DateTime get _today => (widget.clock ?? DateTime.now)();

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String text) {
    setState(() {}); // show or hide the clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () => _applyText(text));
  }

  /// Category names are translated in the app, so matching names are found here.
  void _applyText(String text) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final needle = text.trim().toLowerCase();
    final categories = ref.read(visibleCategoriesProvider).value?.values ?? const <CategoryRow>[];
    final ids = needle.isEmpty
        ? <String>{}
        : {
            for (final c in categories)
              if (categoryLabel(l10n, c).toLowerCase().contains(needle)) c.id,
          };
    ref.read(entryQueryProvider.notifier).setText(text, ids);
  }

  Future<void> _openFilters(List<AccountRow> accounts, List<CategoryRow> categories) async {
    final picked = await showFilterSheet(
      context,
      current: ref.read(entryQueryProvider),
      accounts: accounts,
      categories: categories,
      today: _today,
    );
    if (picked != null) ref.read(entryQueryProvider.notifier).setFilters(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final query = ref.watch(entryQueryProvider);
    final entries = ref.watch(entrySearchResultsProvider);
    final accountRows = [
      for (final b in ref.watch(accountBalancesProvider).value ?? const <AccountBalance>[])
        b.account,
    ];
    final accounts = <String, AccountRow>{for (final a in accountRows) a.id: a};
    final categories = ref.watch(visibleCategoriesProvider).value ?? const <String, CategoryRow>{};
    final searching = !query.isEmpty;
    final filterCount = query.activeFilters;

    final header = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.gutterMobile,
        AppSpace.s2,
        AppSpace.gutterMobile,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _search,
            onChanged: _onSearch,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.activitySearchHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: l10n.activitySearchClear,
                      onPressed: () {
                        setState(_search.clear);
                        _debounce?.cancel();
                        _applyText('');
                      },
                    ),
            ),
          ),
          const SizedBox(height: AppSpace.s2),
          Wrap(
            spacing: AppSpace.s2,
            runSpacing: AppSpace.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              (filterCount == 0 ? OutlinedButton.icon : FilledButton.tonalIcon)(
                onPressed: () => _openFilters(
                  accountRows,
                  categories.values.where((c) => c.archivedAt == null).toList(),
                ),
                icon: const Icon(Icons.tune),
                label: Text(
                  filterCount == 0 ? l10n.activityFilters : l10n.activityFiltersCount(filterCount),
                ),
              ),
              if (filterCount > 0)
                TextButton(
                  onPressed: () => ref.read(entryQueryProvider.notifier).clearFilters(),
                  child: Text(l10n.activityClearFilters),
                ),
            ],
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.activityTitle)),
      floatingActionButton: (entries.value?.isNotEmpty ?? false)
          ? FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.quickAdd),
              icon: const Icon(Icons.add),
              label: Text(l10n.homeAddEntry),
            )
          : null,
      body: SafeArea(
        child: switch (entries) {
          AsyncData(:final value) when value.isEmpty && !searching => const _Empty(),
          AsyncData(:final value) => Column(
            children: [
              header,
              Expanded(
                child: value.isEmpty
                    ? _NoMatches(
                        onClear: filterCount > 0
                            ? () => ref.read(entryQueryProvider.notifier).clearFilters()
                            : null,
                      )
                    : _List(
                        entries: value,
                        accounts: accounts,
                        categories: categories,
                        today: _today,
                        footer: value.length >= entryListLimit
                            ? Padding(
                                padding: const EdgeInsetsDirectional.all(AppSpace.gutterMobile),
                                child: Text(
                                  l10n.activityShowingLatest,
                                  style: text.bodySmall?.copyWith(color: colors.inkMuted),
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : null,
                      ),
              ),
            ],
          ),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }
}

class _NoMatches extends StatelessWidget {
  const _NoMatches({this.onClear});

  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(AppSpace.gutterMobile),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.activityNoMatchesTitle, style: text.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: AppSpace.s2),
            Text(
              l10n.activityNoMatchesBody,
              style: text.bodyLarge?.copyWith(color: colors.inkMuted),
              textAlign: TextAlign.center,
            ),
            if (onClear != null) ...[
              const SizedBox(height: AppSpace.s4),
              OutlinedButton(onPressed: onClear, child: Text(l10n.activityClearFilters)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.gutterMobile),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.activityEmptyTitle, style: text.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: AppSpace.s2),
            Text(
              l10n.activityEmptyBody,
              style: text.bodyLarge?.copyWith(color: colors.inkMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.s6),
            FilledButton.icon(
              onPressed: () => context.push(AppRoutes.quickAdd),
              icon: const Icon(Icons.add),
              label: Text(l10n.homeAddEntry),
            ),
          ],
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({
    required this.entries,
    required this.accounts,
    required this.categories,
    required this.today,
    this.footer,
  });

  final Widget? footer;
  final List<TransactionRow> entries;
  final Map<String, AccountRow> accounts;
  final Map<String, CategoryRow> categories;
  final DateTime today;

  String _dayLabel(AppLocalizations l10n, String locale, String isoDay) {
    final t = DateTime(today.year, today.month, today.day);
    if (isoDay == isoDate(t)) return l10n.entryToday;
    if (isoDay == isoDate(t.subtract(const Duration(days: 1)))) return l10n.entryYesterday;
    return DateFormat.yMMMEd(locale == 'ur' ? 'ur_PK' : 'en_PK').format(DateTime.parse(isoDay));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final fmt = MoneyFormatter(locale);

    final children = <Widget>[];
    String? day;
    for (final e in entries) {
      if (e.occurredOn != day) {
        day = e.occurredOn;
        children.add(
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.gutterMobile,
              AppSpace.s6,
              AppSpace.gutterMobile,
              AppSpace.s2,
            ),
            child: Semantics(
              header: true,
              child: Text(
                _dayLabel(l10n, locale, e.occurredOn),
                style: text.titleSmall?.copyWith(color: colors.inkMuted),
              ),
            ),
          ),
        );
      }
      children.add(EntryListRow(entry: e, accounts: accounts, categories: categories, fmt: fmt));
    }
    if (footer != null) children.add(footer!);
    // Room for the floating button over the last row.
    children.add(const SizedBox(height: 96));
    return ListView(children: children);
  }
}

/// One entry in a list (Activity, Home recent): title, detail, signed amount; tap to edit.
class EntryListRow extends StatelessWidget {
  const EntryListRow({
    super.key,
    required this.entry,
    required this.accounts,
    required this.categories,
    required this.fmt,
  });

  final TransactionRow entry;
  final Map<String, AccountRow> accounts;
  final Map<String, CategoryRow> categories;
  final MoneyFormatter fmt;

  /// Adjustments are made by balance checks, not typed, so they are only deleted (with Undo),
  /// never edited in the expense form.
  Future<void> _adjustmentActions(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final delete = await showOptionSheet<bool>(context, [
      (true, const Icon(Icons.delete_outline), l10n.activityDeleteAdjustment),
    ], null);
    if (delete != true || !context.mounted) return;
    final container = ProviderScope.containerOf(context, listen: false);
    final repo = container.read(transactionsRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    await repo.delete(entry.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.entryDeleted),
        // Undo snackbars close on their own (Flutter keeps snackbars with an action
        // open until dismissed by default).
        persist: false,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(label: l10n.entryUndo, onPressed: () => repo.restore(entry.id)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final account = accounts[entry.accountId];
    final accountName = account?.name ?? '';
    final category = entry.categoryId == null ? null : categories[entry.categoryId];

    final title = switch (entry.type) {
      TxnType.transfer => l10n.activityTransfer(
        accountName,
        accounts[entry.toAccountId]?.name ?? '',
      ),
      TxnType.adjustment => l10n.activityAdjustment,
      _ => category == null ? l10n.entryUncategorized : categoryLabel(l10n, category),
    };
    final detail = [
      ?entry.counterparty,
      ?entry.note,
      if (entry.type != TxnType.transfer) accountName,
    ].where((s) => s.isNotEmpty).join('   ');

    final money = Money.minor(entry.amount, Currency.tryFromCode(entry.currency) ?? Currency.pkr);
    final amount = switch (entry.type) {
      TxnType.expense => fmt.format(-money, hideZeroFraction: true),
      TxnType.income => fmt.format(money, showPlus: true, hideZeroFraction: true),
      TxnType.adjustment => fmt.format(money, showPlus: true, hideZeroFraction: true),
      _ => fmt.format(money, hideZeroFraction: true),
    };

    return Semantics(
      button: true,
      label: l10n.activityRowSemantics(title, amount, accountName),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => entry.type == TxnType.adjustment
            ? _adjustmentActions(context)
            : context.push(AppRoutes.entryEdit(entry.id)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.gutterMobile,
              vertical: AppSpace.s2,
            ),
            child: Row(
              children: [
                if (account != null) AccountIcon(AccountKind.of(account.type, account.provider)),
                const SizedBox(width: AppSpace.s4),
                // Text takes the room it needs, cut short with "…" when long; the amount keeps
                // up to two fifths of the row and wraps rather than pushing the layout around.
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: text.bodyLarge,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (detail.isNotEmpty)
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(color: colors.inkMuted),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.s4),
                Flexible(
                  flex: 2,
                  child: Text(
                    amount,
                    textAlign: TextAlign.end,
                    style: text.titleMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: entry.type == TxnType.transfer ? colors.inkMuted : colors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
