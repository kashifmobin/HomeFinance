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
import '../domain/entry_draft.dart';

/// The latest entries, newest first. Search, filters and paging arrive in slice 6.
final recentEntriesProvider = StreamProvider.autoDispose<List<TransactionRow>>((ref) {
  final profileId = ref.watch(currentProfileIdProvider);
  if (profileId == null) return Stream.value(const []);
  return ref.watch(transactionsDaoProvider).watchRecent(profileId, limit: 200);
});

final _visibleCategoriesProvider = StreamProvider.autoDispose<Map<String, CategoryRow>>((ref) {
  final profileId = ref.watch(currentProfileIdProvider);
  if (profileId == null) return Stream.value(const {});
  return ref
      .watch(categoriesDaoProvider)
      .watchVisible(profileId)
      .map((list) => {for (final c in list) c.id: c});
});

/// Entries grouped by day (TXN-05, TXN-06). Tap one to edit or delete it.
class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key, this.clock});

  /// For tests ("Today" / "Yesterday").
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final entries = ref.watch(recentEntriesProvider);
    final accounts = <String, AccountRow>{
      for (final b in ref.watch(accountBalancesProvider).value ?? const <AccountBalance>[])
        b.account.id: b.account,
    };
    final categories = ref.watch(_visibleCategoriesProvider).value ?? const {};

    return Scaffold(
      appBar: AppBar(title: Text(l10n.activityTitle)),
      floatingActionButton: (entries.value?.isNotEmpty ?? false)
          ? FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.entryNew),
              icon: const Icon(Icons.add),
              label: Text(l10n.homeAddEntry),
            )
          : null,
      body: SafeArea(
        child: switch (entries) {
          AsyncData(:final value) when value.isEmpty => const _Empty(),
          AsyncData(:final value) => _List(
            entries: value,
            accounts: accounts,
            categories: categories,
            today: (clock ?? DateTime.now)(),
          ),
          _ => const SizedBox.shrink(),
        },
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
              onPressed: () => context.push(AppRoutes.entryNew),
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
  });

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
      children.add(_EntryRow(entry: e, accounts: accounts, categories: categories, fmt: fmt));
    }
    // Room for the floating button over the last row.
    children.add(const SizedBox(height: 96));
    return ListView(children: children);
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.entry,
    required this.accounts,
    required this.categories,
    required this.fmt,
  });

  final TransactionRow entry;
  final Map<String, AccountRow> accounts;
  final Map<String, CategoryRow> categories;
  final MoneyFormatter fmt;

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
      _ => fmt.format(money, hideZeroFraction: true),
    };

    return Semantics(
      button: true,
      label: l10n.activityRowSemantics(title, amount, accountName),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => context.push(AppRoutes.entryEdit(entry.id)),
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
                Expanded(
                  child: OverflowBar(
                    alignment: MainAxisAlignment.spaceBetween,
                    overflowAlignment: OverflowBarAlignment.end,
                    spacing: AppSpace.s4,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(title, style: text.bodyLarge),
                          if (detail.isNotEmpty)
                            Text(
                              detail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(color: colors.inkMuted),
                            ),
                        ],
                      ),
                      Text(
                        amount,
                        style: text.titleMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: entry.type == TxnType.transfer ? colors.inkMuted : colors.ink,
                        ),
                      ),
                    ],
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
