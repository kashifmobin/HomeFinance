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
import '../../../core/money/money.dart';
import '../../../core/money/money_formatter.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/domain/account_kind.dart';
import '../../accounts/domain/accounts_providers.dart';
import '../../accounts/presentation/account_icon.dart';
import '../../budgets/presentation/budget_warning.dart';
import '../../categories/presentation/category_label.dart';
import '../data/transactions_repository.dart';
import '../domain/entry_draft.dart';
import '../domain/tag_text.dart';
import 'option_sheet.dart';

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
  const EntryScreen({super.key, this.transactionId, this.prefill, this.clock});

  /// Values carried over from quick add ("More details").
  final EntryPrefill? prefill;

  /// Edit this entry (TXN-06) instead of adding one.
  final String? transactionId;

  /// For tests.
  final DateTime Function()? clock;

  @override
  ConsumerState<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends ConsumerState<EntryScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _counterparty = TextEditingController();
  final _tagInput = TextEditingController();
  List<String> _tags = const [];

  EntryType _type = EntryType.expense;
  String? _accountId;
  String? _toAccountId;
  PayMethod? _method; // null = follow the account

  /// The person's own name when the method is `other` ("Meezan app"), else empty.
  String _methodLabel = '';
  CategoryRow? _category;
  PurposeType? _purpose; // null = follow the category
  late DateTime _day = _today();
  Map<String, EntryFieldError> _errors = const {};
  String? _saveError;
  bool _saving = false;

  /// False while an existing entry is being read.
  bool _ready = true;

  bool get _isEdit => widget.transactionId != null;

  @override
  void initState() {
    super.initState();
    final p = widget.prefill;
    if (p != null) {
      _type = p.type;
      _amount.text = p.amountText;
      _accountId = p.accountId;
      _method = p.method;
      _category = p.category;
      if (p.day != null) _day = p.day!;
      _note.text = p.note;
    }
    if (_isEdit) {
      _ready = false;
      _load(widget.transactionId!);
    }
  }

  Future<void> _load(String id) async {
    final stored = await ref.read(transactionsRepositoryProvider).load(id);
    final row = stored?.row;
    final categoryId = row?.categoryId;
    final category = categoryId == null
        ? null
        : await ref.read(categoriesDaoProvider).findById(categoryId);
    if (!mounted) return;
    setState(() {
      _ready = true;
      if (row == null) {
        _saveError = AppLocalizations.of(context).entryErrorNotFound;
        return;
      }
      _type = switch (row.type) {
        TxnType.income => EntryType.income,
        TxnType.transfer => EntryType.transfer,
        TxnType.expense || TxnType.adjustment => EntryType.expense,
      };
      final currency = Currency.tryFromCode(row.currency) ?? Currency.pkr;
      _amount.text = MoneyFormatter.plain(Money.minor(row.amount, currency));
      _accountId = row.accountId;
      _toAccountId = row.toAccountId;
      _method = row.method;
      _methodLabel = row.methodLabel ?? '';
      _category = category;
      _purpose = row.purpose;
      _day = DateTime.parse(row.occurredOn);
      _note.text = row.note ?? '';
      _counterparty.text = row.counterparty ?? '';
      _tags = stored!.tags;
    });
  }

  static final _tagSeparator = RegExp('[,\u060C]');

  /// Built-in methods, the person's own names used before, and "Other, type a name".
  Future<void> _pickMethod(PayMethod current, AppLocalizations l10n) async {
    final profileId = ref.read(currentProfileIdProvider);
    final labels = profileId == null
        ? const <String>[]
        : await ref.read(transactionsDaoProvider).usedMethodLabels(profileId);
    if (!mounted) return;
    const newName = '\u0000new';
    final selected = current == PayMethod.other && _methodLabel.isNotEmpty
        ? 'label:$_methodLabel'
        : current.dbValue;
    final picked = await _pick<String>([
      for (final m in PayMethod.values) (m.dbValue, null, l10n.payMethod(m.name)),
      for (final label in labels) ('label:$label', null, label),
      (newName, const Icon(Icons.add), l10n.entryMethodOtherNamed),
    ], selected);
    if (picked == null || !mounted) return;
    if (picked == newName) {
      final name = await _askMethodName(l10n);
      if (name == null || name.trim().isEmpty || !mounted) return;
      setState(() {
        _method = PayMethod.other;
        _methodLabel = name.trim();
      });
    } else if (picked.startsWith('label:')) {
      setState(() {
        _method = PayMethod.other;
        _methodLabel = picked.substring('label:'.length);
      });
    } else {
      setState(() {
        _method = PayMethod.values.firstWhere((m) => m.dbValue == picked);
        _methodLabel = '';
      });
    }
  }

  Future<String?> _askMethodName(AppLocalizations l10n) =>
      showDialog<String>(context: context, builder: (context) => const _MethodNameDialog());

  /// Turns what is typed in the tag field into chips (on a comma, or all of it on submit).
  void _takeTags({bool all = false}) {
    final text = _tagInput.text;
    final cut = all ? text.length : text.lastIndexOf(_tagSeparator) + 1;
    if (cut <= 0) return;
    final added = TagText.parse(text.substring(0, cut));
    setState(() {
      _tags = TagText.clean([..._tags, ...added]);
      _tagInput.text = text.substring(cut).trimLeft();
    });
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final id = widget.transactionId!;
    final repo = ref.read(transactionsRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    await repo.delete(id);
    if (!mounted) return;
    context.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.entryDeleted),
        // Undo snackbars close on their own (Flutter keeps snackbars with an action
        // open until dismissed by default).
        persist: false,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(label: l10n.entryUndo, onPressed: () => repo.restore(id)),
      ),
    );
  }

  DateTime _now() => (widget.clock ?? DateTime.now)();
  DateTime _today() {
    final n = _now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _counterparty.dispose();
    _tagInput.dispose();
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
      methodLabel: _methodLabel,
      purpose: _effectivePurpose,
      occurredOn: _day,
      categoryId: _category?.id,
      note: _note.text,
      counterparty: _counterparty.text,
      tags: [..._tags, ...TagText.parse(_tagInput.text)],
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
      final editId = widget.transactionId;
      if (editId != null) {
        await repo.update(editId, input);
        if (!mounted) return;
        context.pop();
        messenger.showSnackBar(SnackBar(content: Text(l10n.entryChangesSaved)));
        return;
      }
      final id = await repo.create(input);
      if (!mounted) return;
      final warning = input.type == EntryType.expense
          ? await budgetWarningAfterSave(
              ref,
              l10n,
              MoneyFormatter(Localizations.localeOf(context).languageCode),
              categoryId: input.categoryId,
              day: input.occurredOn,
            )
          : null;
      if (!mounted) return;
      context.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(savedWithWarning(l10n.entrySaved(_type.name), warning)),
          // Undo snackbars close on their own (Flutter keeps snackbars with an action
          // open until dismissed by default).
          persist: false,
          duration: const Duration(seconds: 5),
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
          EntrySaveError.notFound => l10n.entryErrorNotFound,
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
        EntryFieldError.counterpartyTooLong => l10n.entryErrorCounterpartyTooLong,
        EntryFieldError.tooManyTags => l10n.entryErrorTooManyTags,
        EntryFieldError.tagTooLong => l10n.entryErrorTagTooLong,
        EntryFieldError.methodLabelTooLong => l10n.entryErrorMethodLabelTooLong,
        EntryFieldError.noteTooLong => l10n.entryErrorNoteTooLong,
      };

  String _dayLabel(AppLocalizations l10n, String locale) {
    final today = _today();
    if (_day == today) return l10n.entryToday;
    if (_day == today.subtract(const Duration(days: 1))) return l10n.entryYesterday;
    return DateFormat.yMMMd(locale == 'ur' ? 'ur_PK' : 'en_PK').format(_day);
  }

  Future<T?> _pick<T>(List<(T, Widget?, String)> options, T selected) =>
      showOptionSheet(context, options, selected);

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

    if (!_ready) {
      return Scaffold(appBar: AppBar(title: Text(l10n.entryEditTitle)));
    }

    if (!_isEdit && accountsAsync.hasValue && accounts.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.entryTitle)),
        body: NoAccountsPrompt(onAdd: () => context.pushReplacement(AppRoutes.accountNew)),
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
      appBar: AppBar(
        title: Text(_isEdit ? l10n.entryEditTitle : l10n.entryTitle),
        actions: [
          if (_isEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.entryDelete,
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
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
              autofocus: !_isEdit,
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
                          _methodLabel = '';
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
                      value: method == PayMethod.other && _methodLabel.isNotEmpty
                          ? _methodLabel
                          : l10n.payMethod(method.name),
                      error: _errorText('method', l10n),
                      onTap: () => _pickMethod(method, l10n),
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
            const SizedBox(height: AppSpace.s4),
            TextField(
              controller: _counterparty,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l10n.entryCounterpartyLabel,
                errorText: _errorText('counterparty', l10n),
              ),
            ),
            const SizedBox(height: AppSpace.s4),
            TextField(
              controller: _tagInput,
              onChanged: (_) => _takeTags(),
              onSubmitted: (_) => _takeTags(all: true),
              decoration: InputDecoration(
                labelText: l10n.entryTagsLabel,
                helperText: l10n.entryTagsHelp,
                errorText: _errorText('tags', l10n),
              ),
            ),
            if (_tags.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s2),
              Wrap(
                spacing: AppSpace.s2,
                runSpacing: AppSpace.s2,
                children: [
                  for (final tag in _tags)
                    InputChip(
                      label: Text(tag),
                      deleteButtonTooltipMessage: l10n.entryTagRemove(tag),
                      onDeleted: () => setState(() => _tags = [..._tags]..remove(tag)),
                    ),
                ],
              ),
            ],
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

/// Asks for the person's own payment method name. Owns its text controller, so it is disposed
/// only after the dialog has finished closing.
class _MethodNameDialog extends StatefulWidget {
  const _MethodNameDialog();

  @override
  State<_MethodNameDialog> createState() => _MethodNameDialogState();
}

class _MethodNameDialogState extends State<_MethodNameDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.entryMethodNameTitle),
      content: TextField(
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(hintText: l10n.entryMethodNameHint),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.lockForgotCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_name.text),
          child: Text(l10n.entryMethodNameSave),
        ),
      ],
    );
  }
}

/// What quick add hands to the full form.
@immutable
class EntryPrefill {
  const EntryPrefill({
    required this.type,
    this.amountText = '',
    this.accountId,
    this.method,
    this.category,
    this.day,
    this.note = '',
  });

  final EntryType type;
  final String amountText;
  final String? accountId;
  final PayMethod? method;
  final CategoryRow? category;
  final DateTime? day;
  final String note;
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

/// Shown instead of an entry form when there is no account to use yet.
class NoAccountsPrompt extends StatelessWidget {
  const NoAccountsPrompt({super.key, required this.onAdd});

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
