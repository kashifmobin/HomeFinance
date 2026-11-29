import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../core/db/app_database.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_formatter.dart';
import '../../../l10n/app_localizations.dart';
import '../data/accounts_repository.dart';

/// Saves a balance check and shows what happened. [actual] null = "Yes, it's right".
Future<void> saveBalanceCheck(
  BuildContext context,
  WidgetRef ref, {
  required AccountRow account,
  required Money inApp,
  Money? actual,
}) async {
  final l10n = AppLocalizations.of(context);
  final fmt = MoneyFormatter(Localizations.localeOf(context).languageCode);
  final messenger = ScaffoldMessenger.of(context);
  final diff = await ref.read(accountsRepositoryProvider).reconcile(account.id, actual ?? inApp);
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        diff.isZero
            ? l10n.reconcileConfirmed
            : l10n.reconcileAdjusted(fmt.format(diff, showPlus: true, hideZeroFraction: true)),
      ),
    ),
  );
}

/// "My cash is actually X" (ACC-03): shows the app's balance and asks for the real one.
Future<void> showReconcileSheet(
  BuildContext context, {
  required AccountRow account,
  required Money inApp,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _ReconcileSheet(account: account, inApp: inApp),
);

class _ReconcileSheet extends ConsumerStatefulWidget {
  const _ReconcileSheet({required this.account, required this.inApp});

  final AccountRow account;
  final Money inApp;

  @override
  ConsumerState<_ReconcileSheet> createState() => _ReconcileSheetState();
}

class _ReconcileSheetState extends ConsumerState<_ReconcileSheet> {
  late final _actual = TextEditingController(text: MoneyFormatter.plain(widget.inApp));
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _actual.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final currency = Currency.tryFromCode(widget.account.currency) ?? Currency.pkr;
    final actual = Money.tryParse(_actual.text, currency);
    if (actual == null) {
      setState(() => _error = l10n.accountErrorAmount);
      return;
    }
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    await saveBalanceCheck(
      context,
      ref,
      account: widget.account,
      inApp: widget.inApp,
      actual: actual,
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final fmt = MoneyFormatter(Localizations.localeOf(context).languageCode);
    final currency = Currency.tryFromCode(widget.account.currency) ?? Currency.pkr;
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
            Text('${l10n.reconcileTitle}: ${widget.account.name}', style: text.titleLarge),
            const SizedBox(height: AppSpace.s2),
            Text(
              l10n.reconcileInApp(fmt.format(widget.inApp, hideZeroFraction: true)),
              style: text.bodyLarge?.copyWith(color: colors.inkMuted),
            ),
            const SizedBox(height: AppSpace.s4),
            TextField(
              controller: _actual,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: InputDecoration(
                labelText: l10n.reconcileActualLabel,
                prefixText: '${MoneyFormatter.symbolFor(currency)} ',
                helperText: l10n.reconcileHelp,
                helperMaxLines: 3,
                errorText: _error,
              ),
            ),
            const SizedBox(height: AppSpace.s6),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSize.minTapTarget),
              ),
              child: Text(l10n.reconcileSave),
            ),
          ],
        ),
      ),
    );
  }
}
