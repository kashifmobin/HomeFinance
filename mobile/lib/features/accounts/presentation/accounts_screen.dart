import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../core/db/daos/accounts_dao.dart';
import '../../../core/money/money_formatter.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/account_kind.dart';
import '../domain/accounts_providers.dart';
import '../domain/reconcile.dart';
import 'account_icon.dart';
import 'reconcile_sheet.dart';

/// Accounts with their live balances and the total (ACC-01, ACC-02). Reads Drift only.
class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key, this.clock});

  /// For tests (when a balance check is due).
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final balances = ref.watch(accountBalancesProvider);
    final hasAccounts = balances.value?.isNotEmpty ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountsTitle)),
      floatingActionButton: hasAccounts
          ? FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.accountNew),
              icon: const Icon(Icons.add),
              label: Text(l10n.accountsAdd),
            )
          : null,
      body: SafeArea(
        child: switch (balances) {
          AsyncData(:final value) when value.isEmpty => const _Empty(),
          AsyncData(:final value) => _List(value, now: (clock ?? DateTime.now)()),
          AsyncError() => const _Empty(),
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
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AccountIcon(AccountKind.cash, size: 64),
              const SizedBox(height: AppSpace.s4),
              Text(l10n.accountsEmptyTitle, style: text.titleLarge, textAlign: TextAlign.center),
              const SizedBox(height: AppSpace.s2),
              Text(
                l10n.accountsEmptyBody,
                style: text.bodyLarge?.copyWith(color: colors.inkMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpace.s6),
              FilledButton.icon(
                onPressed: () => context.push(AppRoutes.accountNew),
                icon: const Icon(Icons.add),
                label: Text(l10n.accountsAdd),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List(this.balances, {required this.now});

  final DateTime now;

  final List<AccountBalance> balances;

  AccountBalance? _due() {
    final due = balances.where((b) => reconcileDue(b.account, now)).toList()
      ..sort(
        (a, b) => (a.account.reconciledAt ?? a.account.createdAt).compareTo(
          b.account.reconciledAt ?? b.account.createdAt,
        ),
      );
    return due.firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final fmt = MoneyFormatter(Localizations.localeOf(context).languageCode);
    final totals = sumBalances(balances).values.toList();

    return ListView(
      // Room for the floating button over the last row.
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.gutterMobile,
        AppSpace.s4,
        AppSpace.gutterMobile,
        96,
      ),
      children: [
        // The total is the point of this screen: large, plain, no card around it.
        Semantics(
          container: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.accountsTotalLabel,
                style: text.bodyMedium?.copyWith(color: colors.inkMuted),
              ),
              for (final total in totals)
                Text(
                  fmt.format(total, hideZeroFraction: true),
                  style: text.displaySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: total.isNegative ? colors.danger : colors.ink,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        // One "Still right?" card at a time: the account checked longest ago (FAST-12).
        if (_due() case final due?) ...[
          _ReconcileCard(item: due, fmt: fmt),
          const SizedBox(height: AppSpace.s6),
        ],
        Material(
          color: colors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            side: BorderSide(color: colors.border),
          ),
          child: Column(
            children: [
              for (final (i, b) in balances.indexed) ...[
                if (i > 0) Divider(height: 1, indent: 72, color: colors.border),
                _AccountTile(b, fmt),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ReconcileCard extends ConsumerWidget {
  const _ReconcileCard({required this.item, required this.fmt});

  final AccountBalance item;
  final MoneyFormatter fmt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final amount = fmt.format(item.balance, hideZeroFraction: true);
    return Material(
      color: colors.accentSoft,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(header: true, child: Text(l10n.reconcileCardTitle, style: text.titleMedium)),
            const SizedBox(height: AppSpace.s1),
            Text(l10n.reconcileCardBody(item.account.name, amount), style: text.bodyLarge),
            const SizedBox(height: AppSpace.s4),
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                FilledButton(
                  onPressed: () =>
                      saveBalanceCheck(context, ref, account: item.account, inApp: item.balance),
                  child: Text(l10n.reconcileYes),
                ),
                OutlinedButton(
                  onPressed: () =>
                      showReconcileSheet(context, account: item.account, inApp: item.balance),
                  child: Text(l10n.reconcileFix),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile(this.item, this.fmt);

  final AccountBalance item;
  final MoneyFormatter fmt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final a = item.account;
    final kind = AccountKind.of(a.type, a.provider);
    final kindLabel = l10n.accountKind(kind.name);
    final detail = [
      if (a.provider != null && kind.provider == null) a.provider! else kindLabel,
      // Digits stay left-to-right inside Urdu text.
      if (a.last4 != null) '\u2066•••• ${a.last4}\u2069',
    ].join('   ');
    final amount = fmt.format(item.balance, hideZeroFraction: true);

    return Semantics(
      button: true,
      label: l10n.accountTileSemantics(a.name, kindLabel, amount),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => context.push(AppRoutes.accountEdit(a.id)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.s4,
              vertical: AppSpace.s2 + AppSpace.s1,
            ),
            child: Row(
              children: [
                AccountIcon(kind),
                const SizedBox(width: AppSpace.s4),
                // Side by side when it fits; with large text the balance drops below the name.
                Expanded(
                  child: OverflowBar(
                    alignment: MainAxisAlignment.spaceBetween,
                    overflowAlignment: OverflowBarAlignment.end,
                    spacing: AppSpace.s4,
                    overflowSpacing: AppSpace.s1,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(a.name, style: text.bodyLarge),
                          Text(detail, style: text.bodySmall?.copyWith(color: colors.inkMuted)),
                        ],
                      ),
                      Text(
                        amount,
                        style: text.titleMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: item.balance.isNegative ? colors.danger : colors.ink,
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
