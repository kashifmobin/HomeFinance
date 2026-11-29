import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../core/api/api_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/domain/accounts_providers.dart';
import 'home_dashboard.dart';

/// Home: the dashboard once there is an account, else a first step. Reads Drift only.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.signOutConfirmTitle),
        content: Text(l10n.signOutConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.signOutCancel),
          ),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.signOut)),
        ],
      ),
    );
    // The router moves to Sign in once the local session is gone.
    if (confirmed ?? false) await ref.read(authRepositoryProvider).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final balances = ref.watch(accountBalancesProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.quickAdd),
        icon: const Icon(Icons.add),
        label: Text(l10n.homeAddEntry),
      ),
      appBar: AppBar(
        title: Text(l10n.homeTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.translate),
            tooltip: l10n.languageTooltip,
            onPressed: () => context.push(AppRoutes.language),
          ),
          PopupMenuButton<void>(
            tooltip: l10n.homeMenuTooltip,
            itemBuilder: (context) => [
              PopupMenuItem<void>(
                onTap: () => context.push(AppRoutes.activity),
                child: Text(l10n.homeMenuActivity),
              ),
              PopupMenuItem<void>(
                onTap: () => context.push(AppRoutes.insights),
                child: Text(l10n.homeMenuInsights),
              ),
              PopupMenuItem<void>(
                onTap: () => context.push(AppRoutes.budgets),
                child: Text(l10n.homeMenuBudgets),
              ),
              PopupMenuItem<void>(
                onTap: () => context.push(AppRoutes.accounts),
                child: Text(l10n.homeMenuAccounts),
              ),
              PopupMenuItem<void>(
                onTap: () => context.push(AppRoutes.backup),
                child: Text(l10n.homeMenuBackup),
              ),
              PopupMenuItem<void>(
                onTap: () => context.push(AppRoutes.reminder),
                child: Text(l10n.homeMenuReminder),
              ),
              PopupMenuItem<void>(
                onTap: () => context.push(AppRoutes.appLock),
                child: Text(l10n.homeMenuAppLock),
              ),
              PopupMenuItem<void>(
                onTap: () => _confirmSignOut(context, ref),
                child: Text(l10n.signOut),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: switch (balances) {
          AsyncData(:final value) when value.isNotEmpty => HomeDashboard(balances: value),
          AsyncData() => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.gutterMobile),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.homeEmptyTitle, style: text.titleLarge, textAlign: TextAlign.center),
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    l10n.homeEmptyBody,
                    style: text.bodyLarge?.copyWith(color: colors.inkMuted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpace.s6),
                  // One clear action: everything starts with an account.
                  OutlinedButton.icon(
                    onPressed: () => context.push(AppRoutes.accountNew),
                    icon: const Icon(Icons.add),
                    label: Text(l10n.accountsAdd),
                  ),
                ],
              ),
            ),
          ),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }
}
