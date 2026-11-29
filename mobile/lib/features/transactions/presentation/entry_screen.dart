import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/db/tables/ledger_enums.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money_formatter.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/domain/account_kind.dart';
import '../../accounts/domain/accounts_providers.dart';
import '../../accounts/presentation/account_icon.dart';
import '../../categories/presentation/category_label.dart';
import '../data/transactions_repository.dart';
import '../domain/entry_draft.dart';

/// Categories the signed-in profile can pick for expenses or income.
final pickableCategoriesProvider = StreamProvider.autoDispose
    .family<List<CategoryRow>, CategoryKind>((ref, kind) {
      final profileId = ref.watch(currentProfileIdProvider);
      if (profileId == null) return Stream.value(const []);
      return ref.watch(categoriesDaoProvider).watchPickable(profileId, kind);
    });

/// Add an expense, income or transfer (TXN-01 to TXN-04, TXN-11). Saves to Drift only, so it
/// works offline. Only the amount and account (and, for a transfer, the target) are required.
class EntryScreen extends ConsumerStatefulWidget {
  const EntryScreen({super.key, this.clock});

  /// For tests.
  final DateTime Function()? clock;

  @override
  ConsumerState<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends ConsumerState<EntryScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();

  EntryType _type = EntryType.expense;
  String? _accountId;
  String? _toAccountId;
  PayMethod? _method; // null = follow the account
  CategoryRow? _category;
  PurposeType? _purpose; // null = follow the category
  late DateTime _day = _today();
  Map<String, EntryFieldError> _errors = const {};
  String? _saveError;
  bool _saving = false;

  DateTime _now() => (widget.clock ?? DateTime.now)();
  DateTime _today() {
    final n = _now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  List<AccountRow> _openAccounts(List<AccountRow> all) =>
      all.where((a) => a.archivedAt == null).toList();

  AccountRow? _account(List<AccountRow> accounts) {
    for (final a in accounts) {
      if (a.id == _accountId) return a;
    }
    return accounts.isEmpty ? null : accounts.first;
  }

  /// The transfer target: the chosen one if it is still valid, else the first other account.
  AccountRow? _toAccount(List<AccountRow> accounts, AccountRow? from) {
    final others = accounts.where((a) => a.id != from?.id).toList();
    for (final a in others) {
      if (a.id == _toAccountId) return a;
    }
    return others.isEmpty ? null : others.first;
  }

  PayMethod _effectiveMethod(AccountRow? account) =>
      _method ??
      (account == null
          ? PayMethod.cash
          : defaultMethodFor(AccountKind.of(account.type, account.provider)));

  PurposeType get _effectivePurpose => _purpose ?? _category?.purpose ?? PurposeType.spend;

  Future<void> _save(AccountRow? account, AccountRow? toAccount) async {
    final l10n = AppLocalizations.of(context);
    final draft = EntryDraft(
      type: _type,
      amountText: _amount.text,
      currency: Currency.tryFromCode(account?.currency ?? 'PKR') ?? Currency.pkr,
      accountId: account?.id,
      toAccountId: _type == EntryType.transfer ? toAccount?.id : null,
      method: _effectiveMethod(account),
      purpose: _effectivePurpose,
      occurredOn: _day,
      categoryId: _category?.id,
      note: _note.text,
    );
    final input = draft.validate();
    setState(() {
      _errors = draft.errors();
      _saveError = null;
    });
    if (input == null) return;

    setState(() => _saving = true);
    final repo = ref.read(transactionsRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final id = await repo.create(input);
      if (!mounted) return;
      context.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.entrySaved(_type.name)),
          action: SnackBarAction(label: l10n.entryUndo, onPressed: () => repo.undoCreate(id)),
        ),
      );
    } on EntrySaveException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = switch (e.error) {
          EntrySaveError.notSignedIn => l10n.accountErrorNotSignedIn,
          EntrySaveError.accountMissing ||
          EntrySaveError.currencyMismatch => l10n.entryErrorAccountMissing,
          EntrySaveError.transferCurrencyDiffers => l10n.entryErrorCurrencyDiffers,
        };
      });
    }
  }

  String? _errorText(String field, AppLocalizations l10n, {bool hasTwoAccounts = true}) =>
      switch (_errors[field]) {
        null => null,
        EntryFieldError.amountRequired => l10n.entryErrorAmountRequired,
        EntryFieldError.amountInvalid => l10n.accountErrorAmount,
        EntryFieldError.amountNotPositive => l10n.entryErrorAmountNotPositive,
        EntryFieldError.accountRequired => l10n.entryErrorAccountRequired,
        EntryFieldError.toAccountRequired =>
          hasTwoAccounts ? l10n.entryErrorToAccountRequired : l10n.entryTransferNeedsTwo,
        EntryFieldError.sameAccount => l10n.entryErrorSameAccount,
        EntryFieldError.noteTooLong => l10n.entryErrorNoteTooLong,
      };

  String _dayLabel(AppLocalizations l10n, String locale) {
    final today = _today();
    if (_day == today) return l10n.entryToday;
    if (_day == today.subtract(const Duration(days: 1))) return l10n.entryYesterday;
    return DateFormat.yMMMd(locale == 'ur' ? 'ur_PK' : 'en_PK').format(_day);
  }

  Future<T?> _pick<T>(List<(T, Widget?, String)> options, T selected) => showModalBottomSheet<T>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final (value, leading, label) in options)
            ListTile(
              leading: leading,
              title: Text(label),
              selected: value == selected,
              trailing: value == selected ? const Icon(Icons.check) : null,
              onTap: () => Navigator.of(context).pop(value),
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final accountsAsync = ref.watch(accountBalancesProvider);
    final accounts = _openAccounts([...?accountsAsync.value?.map((b) => b.account)]);
    final categoryKind = _type.categoryKind;
    final categories = categoryKind == null
        ? const <CategoryRow>[]
        : ref.watch(pickableCategoriesProvider(categoryKind)).value ?? const <CategoryRow>[];

    if (accountsAsync.hasValue && accounts.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.entryTitle)),
        body: _NoAccounts(onAdd: () => context.pushReplacement(AppRoutes.accountNew)),
      );
    }

    final account = _account(accounts);
    final isTransfer = _type == EntryType.transfer;
    final toAccount = isTransfer ? _toAccount(accounts, account) : null;
    final toKind = toAccount == null ? null : AccountKind.of(toAccount.type, toAccount.provider);
    final kind = account == null ? null : AccountKind.of(account.type, account.provider);
    final currency = Currency.tryFromCode(account?.currency ?? 'PKR') ?? Currency.pkr;
    final method = _effectiveMethod(account);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.entryTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.all(AppSpace.gutterMobile),
          children: [
            SegmentedButton<EntryType>(
              segments: [
                for (final t in EntryType.values)
                  ButtonSegment(value: t, label: Text(l10n.entryType(t.name))),
              ],
              selected: {_type},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() {
                _type = s.single;
                _category = null; // expense and income categories differ; transfers have none
                _purpose = null;
              }),
            ),
            const SizedBox(height: AppSpace.s6),
            TextField(
              controller: _amount,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.done,
              style: text.headlineMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                labelText: l10n.entryAmountLabel,
                prefixText: '${MoneyFormatter.symbolFor(currency)} ',
                errorText: _errorText('amount', l10n),
              ),
            ),
            const SizedBox(height: AppSpace.s6),
            Material(
              color: colors.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                side: BorderSide(color: colors.border),
              ),
              child: Column(
                children: [
                  _PickerRow(
                    label: isTransfer ? l10n.entryFromAccountLabel : l10n.entryAccountLabel,
                    value: account?.name ?? '',
                    leading: kind == null ? null : AccountIcon(kind, size: 32),
                    error: _errorText('account', l10n),
                    onTap: () async {
                      final picked = await _pick([
                        for (final a in accounts)
                          (a.id, AccountIcon(AccountKind.of(a.type, a.provider), size: 32), a.name),
                      ], account?.id);
                      if (picked != null) {
                        setState(() {
                          _accountId = picked;
                          _method = null; // the method follows the new account
                        });
                      }
                    },
                  ),
                  if (isTransfer) ...[
                    Divider(height: 1, color: colors.border),
                    _PickerRow(
                      label: l10n.entryToAccountLabel,
                      value: toAccount?.name ?? '',
                      leading: toKind == null ? null : AccountIcon(toKind, size: 32),
                      error: _errorText('toAccount', l10n, hasTwoAccounts: accounts.length > 1),
                      onTap: () async {
                        final picked = await _pick([
                          for (final a in accounts)
                            if (a.id != account?.id)
                              (
                                a.id,
                                AccountIcon(AccountKind.of(a.type, a.provider), size: 32),
                                a.name,
                              ),
                        ], toAccount?.id);
                        if (picked != null) setState(() => _toAccountId = picked);
                      },
                    ),
                  ],
                  if (!isTransfer) ...[
                    Divider(height: 1, color: colors.border),
                    _PickerRow(
                      label: l10n.entryCategoryLabel,
                      value: _category == null
                          ? l10n.entryUncategorized
                          : categoryLabel(l10n, _category!),
                      onTap: () async {
                        // '' = uncategorized (null means the sheet was dismissed).
                        final picked = await _pick<String>([
                          ('', null, l10n.entryUncategorized),
                          for (final c in categories) (c.id, null, categoryLabel(l10n, c)),
                        ], _category?.id ?? '');
                        if (picked == null || !mounted) return;
                        setState(() {
                          _category = categories.where((c) => c.id == picked).firstOrNull;
                          _purpose = null;
                        });
                      },
                    ),
                    Divider(height: 1, color: colors.border),
                    _PickerRow(
                      label: l10n.entryMethodLabel,
                      value: l10n.payMethod(method.name),
                      onTap: () async {
                        final picked = await _pick([
                          for (final m in PayMethod.values) (m, null, l10n.payMethod(m.name)),
                        ], method);
                        if (picked != null) setState(() => _method = picked);
                      },
                    ),
                  ],
                  Divider(height: 1, color: colors.border),
                  _PickerRow(
                    label: l10n.entryDateLabel,
                    value: _dayLabel(l10n, locale),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _day,
                        firstDate: DateTime(2000),
                        lastDate: _today(),
                      );
                      if (picked != null) setState(() => _day = picked);
                    },
                  ),
                ],
              ),
            ),
            if (_type == EntryType.expense) ...[
              const SizedBox(height: AppSpace.s6),
              Text(l10n.entryPurposeLabel, style: text.titleSmall),
              const SizedBox(height: AppSpace.s2),
              SegmentedButton<PurposeType>(
                segments: [
                  for (final p in PurposeType.values)
                    ButtonSegment(value: p, label: Text(l10n.entryPurpose(p.name))),
                ],
                selected: {_effectivePurpose},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _purpose = s.single),
              ),
            ],
            const SizedBox(height: AppSpace.s6),
            TextField(
              controller: _note,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.entryNoteLabel,
                errorText: _errorText('note', l10n),
              ),
            ),
            if (_saveError != null) ...[
              const SizedBox(height: AppSpace.s4),
              Text(_saveError!, style: text.bodyMedium?.copyWith(color: colors.danger)),
            ],
            const SizedBox(height: AppSpace.s6),
            FilledButton(
              onPressed: _saving ? null : () => _save(account, toAccount),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSize.minTapTarget),
              ),
              child: Text(l10n.entrySave),
            ),
          ],
        ),
      ),
    );
  }
}

/// A "label / current value" row that opens a picker.
class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.leading,
    this.error,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final Widget? leading;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.s4,
              vertical: AppSpace.s2,
            ),
            child: Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: AppSpace.s4)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(label, style: text.bodySmall?.copyWith(color: colors.inkMuted)),
                      Text(value, style: text.bodyLarge),
                      if (error != null)
                        Text(error!, style: text.bodySmall?.copyWith(color: colors.danger)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoAccounts extends StatelessWidget {
  const _NoAccounts({required this.onAdd});

  final VoidCallback onAdd;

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
            Text(l10n.entryNoAccountsTitle, style: text.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: AppSpace.s2),
            Text(
              l10n.entryNoAccountsBody,
              style: text.bodyLarge?.copyWith(color: colors.inkMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.s6),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: Text(l10n.accountsAdd),
            ),
          ],
        ),
      ),
    );
  }
}
