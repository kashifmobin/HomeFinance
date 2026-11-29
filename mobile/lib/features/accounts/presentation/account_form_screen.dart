import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_formatter.dart';
import '../../../l10n/app_localizations.dart';
import '../data/accounts_repository.dart';
import '../domain/account_draft.dart';
import '../domain/account_kind.dart';
import 'account_icon.dart';
import 'reconcile_sheet.dart';

/// Create an account, or edit one when [accountId] is set (ACC-01).
class AccountFormScreen extends ConsumerStatefulWidget {
  const AccountFormScreen({super.key, this.accountId});

  final String? accountId;

  @override
  ConsumerState<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends ConsumerState<AccountFormScreen> {
  final _name = TextEditingController();
  final _provider = TextEditingController();
  final _last4 = TextEditingController();
  final _opening = TextEditingController();

  AccountKind _kind = AccountKind.cash;
  Currency _currency = Currency.pkr;

  /// The name was typed by the person (so changing the kind leaves it alone).
  bool _nameEdited = false;

  /// Opening balance and currency are fixed once the account has transactions.
  bool _moneyLocked = false;
  bool _loading = true;
  bool _saving = false;
  Map<String, AccountFieldError> _errors = const {};
  String? _saveError;

  bool get _isEdit => widget.accountId != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.accountId;
    if (id == null) {
      final profileId = (await ref.read(settingsDaoProvider).get()).currentProfileId;
      final profile = profileId == null
          ? null
          : await ref.read(profilesDaoProvider).findById(profileId);
      if (!mounted) return;
      setState(() {
        _currency = Currency.tryFromCode(profile?.currency ?? 'PKR') ?? Currency.pkr;
        // A new account starts named after its kind.
        _name.text = AppLocalizations.of(context).accountKind(_kind.name);
        _loading = false;
      });
      return;
    }
    final row = await ref.read(accountsDaoProvider).findById(id);
    final locked = row != null && await ref.read(accountsRepositoryProvider).hasTransactions(id);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (row == null) {
        _saveError = AppLocalizations.of(context).accountErrorNotFound;
        return;
      }
      _fill(row);
      _moneyLocked = locked;
    });
  }

  void _fill(AccountRow row) {
    _kind = AccountKind.of(row.type, row.provider);
    _currency = Currency.tryFromCode(row.currency) ?? Currency.pkr;
    _name.text = row.name;
    _nameEdited = true;
    if (_kind.provider == null) _provider.text = row.provider ?? '';
    _last4.text = row.last4 ?? '';
    final opening = Money.minor(row.openingBalance, _currency);
    _opening.text = opening.isZero ? '' : MoneyFormatter.plain(opening);
  }

  @override
  void dispose() {
    _name.dispose();
    _provider.dispose();
    _last4.dispose();
    _opening.dispose();
    super.dispose();
  }

  void _pickKind(AccountKind kind, AppLocalizations l10n) {
    setState(() {
      _kind = kind;
      if (!_nameEdited) _name.text = l10n.accountKind(kind.name);
    });
  }

  AccountDraft get _draft => AccountDraft(
    kind: _kind,
    name: _name.text,
    openingText: _opening.text,
    currency: _currency,
    provider: _provider.text,
    last4: _last4.text,
  );

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final draft = _draft;
    final input = draft.validate();
    setState(() {
      _errors = draft.errors();
      _saveError = null;
    });
    if (input == null) return;

    setState(() => _saving = true);
    final repo = ref.read(accountsRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final id = widget.accountId;
      if (id == null) {
        await repo.create(input);
      } else {
        await repo.update(id, input);
      }
      if (!mounted) return;
      context.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.accountSaved)));
    } on AccountSaveException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        switch (e.error) {
          case AccountSaveError.notFound:
            _saveError = l10n.accountErrorNotFound;
          case AccountSaveError.notSignedIn:
            _saveError = l10n.accountErrorNotSignedIn;
          case AccountSaveError.lockedAfterTransactions:
            _moneyLocked = true;
            _saveError = l10n.accountOpeningLocked;
        }
      });
    }
  }

  Future<void> _checkBalance() async {
    final id = widget.accountId!;
    final row = await ref.read(accountsDaoProvider).findById(id);
    final balance = await ref.read(accountsDaoProvider).balanceOf(id);
    if (!mounted || row == null || balance == null) return;
    await showReconcileSheet(context, account: row, inApp: balance);
    if (!mounted) return;
    // A new adjustment fixes the opening balance from now on.
    final locked = await ref.read(accountsRepositoryProvider).hasTransactions(id);
    if (mounted) setState(() => _moneyLocked = locked);
  }

  String? _errorText(String field, AppLocalizations l10n) => switch (_errors[field]) {
    null => null,
    AccountFieldError.nameRequired => l10n.accountErrorNameRequired,
    AccountFieldError.nameTooLong => l10n.accountErrorNameTooLong,
    AccountFieldError.amountInvalid => l10n.accountErrorAmount,
    AccountFieldError.last4Invalid => l10n.accountErrorLast4,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? l10n.accountEditTitle : l10n.accountNewTitle),
        actions: [
          if (_isEdit && !_loading)
            IconButton(
              icon: const Icon(Icons.fact_check_outlined),
              tooltip: l10n.reconcileTitle,
              onPressed: _checkBalance,
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const SizedBox.shrink()
            : ListView(
                padding: const EdgeInsetsDirectional.all(AppSpace.gutterMobile),
                children: [
                  Text(l10n.accountKindLabel, style: text.titleSmall),
                  const SizedBox(height: AppSpace.s2),
                  Wrap(
                    spacing: AppSpace.s2,
                    runSpacing: AppSpace.s2,
                    children: [
                      for (final kind in AccountKind.values)
                        ChoiceChip(
                          avatar: AccountIcon(kind, size: 24),
                          showCheckmark: false,
                          label: Text(l10n.accountKind(kind.name)),
                          selected: _kind == kind,
                          onSelected: (_) => _pickKind(kind, l10n),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s6),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _nameEdited = true,
                    decoration: InputDecoration(
                      labelText: l10n.accountNameLabel,
                      errorText: _errorText('name', l10n),
                    ),
                  ),
                  if (_kind.hasFreeProvider) ...[
                    const SizedBox(height: AppSpace.s4),
                    TextField(
                      controller: _provider,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(labelText: l10n.accountProviderLabel),
                    ),
                  ],
                  if (_kind.hasLast4) ...[
                    const SizedBox(height: AppSpace.s4),
                    TextField(
                      controller: _last4,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [LengthLimitingTextInputFormatter(4)],
                      decoration: InputDecoration(
                        labelText: l10n.accountLast4Label,
                        helperText: l10n.accountLast4Help,
                        errorText: _errorText('last4', l10n),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpace.s6),
                  TextField(
                    controller: _opening,
                    enabled: !_moneyLocked,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.accountOpeningLabel,
                      prefixText: '${MoneyFormatter.symbolFor(_currency)} ',
                      helperText: _moneyLocked
                          ? l10n.accountOpeningLocked
                          : l10n.accountOpeningHelp,
                      helperMaxLines: 3,
                      errorText: _errorText('opening', l10n),
                      errorMaxLines: 2,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  DropdownButtonFormField<Currency>(
                    initialValue: _currency,
                    decoration: InputDecoration(labelText: l10n.accountCurrencyLabel),
                    items: [
                      for (final c in Currency.supported)
                        DropdownMenuItem(value: c, child: Text(c.code)),
                    ],
                    onChanged: _moneyLocked
                        ? null
                        : (c) => setState(() => _currency = c ?? _currency),
                  ),
                  if (_saveError != null) ...[
                    const SizedBox(height: AppSpace.s4),
                    Text(_saveError!, style: text.bodyMedium?.copyWith(color: colors.danger)),
                  ],
                  const SizedBox(height: AppSpace.s6),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(AppSize.minTapTarget),
                    ),
                    child: Text(l10n.accountSave),
                  ),
                ],
              ),
      ),
    );
  }
}
