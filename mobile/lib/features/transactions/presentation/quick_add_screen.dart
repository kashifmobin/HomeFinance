import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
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
import '../../budgets/presentation/budget_warning.dart';
import '../../categories/presentation/category_label.dart';
import '../data/transactions_repository.dart';
import '../domain/amount_keypad.dart';
import '../domain/entry_draft.dart';
import '../domain/entry_search.dart';
import '../domain/one_line_parser.dart';
import '../domain/quick_add_defaults.dart';
import 'entry_screen.dart';
import 'option_sheet.dart';

/// Quick add (FAST-01): the keypad is open at once and the account, method and category start
/// from the last entry of the same type. A cash expense is the "+" tap, the digits, and Save.
/// No field is required beyond the amount; anything else is in "More details".
class QuickAddScreen extends ConsumerStatefulWidget {
  const QuickAddScreen({super.key, this.clock, this.initialType = EntryType.expense});

  /// Expense, or income for shortcuts such as "Add Eidi".
  final EntryType initialType;

  /// For tests.
  final DateTime Function()? clock;

  @override
  ConsumerState<QuickAddScreen> createState() => _QuickAddScreenState();
}

class _QuickAddScreenState extends ConsumerState<QuickAddScreen> {
  final _note = TextEditingController();
  final _line = TextEditingController();

  /// Who gave, from a typed line such as "eidi Ali 1000".
  String? _counterparty;

  /// Bumped on every typed change, so a slower lookup can't apply an older line.
  int _lineSeq = 0;
  late EntryType _type = widget.initialType;
  String _text = '';
  AccountRow? _account;
  PayMethod _method = PayMethod.cash;
  CategoryRow? _category;
  late DateTime _day = _today();
  bool _noteOpen = false;
  bool _loaded = false;
  bool _saving = false;
  String? _error;

  DateTime _now() => (widget.clock ?? DateTime.now)();
  DateTime _today() {
    final n = _now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void initState() {
    super.initState();
    _loadDefaults();
  }

  @override
  void dispose() {
    _note.dispose();
    _line.dispose();
    super.dispose();
  }

  Currency get _currency => Currency.tryFromCode(_account?.currency ?? 'PKR') ?? Currency.pkr;

  Future<void> _loadDefaults() async {
    final profileId = ref.read(currentProfileIdProvider);
    if (profileId == null) return;
    final accounts = (await ref.read(accountsDaoProvider).watchBalances(profileId).first)
        .map((b) => b.account)
        .where((a) => a.archivedAt == null)
        .toList();
    final last = await ref.read(transactionsDaoProvider).lastEntered(profileId, _type.txnType);
    final categoryId = last?.categoryId;
    final category = categoryId == null
        ? null
        : await ref.read(categoriesDaoProvider).findById(categoryId);
    final d = QuickAddDefaults.resolve(
      last: last,
      openAccounts: accounts,
      categories: {?categoryId: ?category},
    );
    if (!mounted) return;
    setState(() {
      _account = d.account;
      _method = d.method;
      _category = d.category;
      _loaded = true;
    });
  }

  void _press(KeypadKey key) => setState(() {
    _text = AmountKeypad.press(_text, key, _currency);
    _error = null;
  });

  void _switchType(EntryType type) {
    if (type == _type) return;
    setState(() => _type = type);
    unawaited(_loadDefaults());
  }

  /// Fills the screen from a typed line (FAST-03). Only what the line says is changed;
  /// the person still checks it and taps Save. Parsed on the device, never sent anywhere.
  Future<void> _onLine(String line) async {
    final seq = ++_lineSeq;
    final parsed = OneLineParser.parse(line, currency: _currency);
    if (parsed.type != _type) {
      setState(() => _type = parsed.type);
      await _loadDefaults();
    }
    final key = parsed.categoryKey;
    final category = key == null
        ? null
        : await ref.read(categoriesDaoProvider).findBySystemKey(key);
    if (!mounted || seq != _lineSeq) return;

    final accounts = [
      for (final b in ref.read(accountBalancesProvider).value ?? const <AccountBalance>[])
        if (b.account.archivedAt == null) b.account,
    ];
    final method = parsed.method;
    // "jazzcash" also picks your JazzCash account, if you have one.
    final methodAccount = method == null
        ? null
        : accounts
              .where((a) => defaultMethodFor(AccountKind.of(a.type, a.provider)) == method)
              .firstOrNull;

    setState(() {
      final amount = parsed.amount;
      if (amount != null) _text = MoneyFormatter.plain(amount);
      if (category != null && category.archivedAt == null) _category = category;
      if (methodAccount != null) _account = methodAccount;
      if (method != null) _method = method;
      _note.text = parsed.note ?? '';
      _noteOpen = _noteOpen || _note.text.isNotEmpty;
      _counterparty = parsed.counterparty;
      _error = null;
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final input = EntryDraft(
      type: _type,
      amountText: _text,
      currency: _currency,
      accountId: _account?.id,
      method: _method,
      purpose: _category?.purpose ?? PurposeType.spend,
      occurredOn: _day,
      categoryId: _category?.id,
      note: _note.text,
      counterparty: _counterparty ?? '',
    ).validate();
    if (input == null) return;
    setState(() => _saving = true);
    final repo = ref.read(transactionsRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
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
    } on EntrySaveException {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = l10n.entryErrorAccountMissing;
      });
      unawaited(_loadDefaults());
    }
  }

  /// One tap on a favourite saves it for today (FAST-02).
  Future<void> _repeat(TransactionRow template) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    final repo = ref.read(transactionsRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final id = await repo.repeat(template, day: _today());
      if (!mounted) return;
      final warning = template.type == TxnType.expense
          ? await budgetWarningAfterSave(
              ref,
              l10n,
              MoneyFormatter(Localizations.localeOf(context).languageCode),
              categoryId: template.categoryId,
              day: _today(),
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
    } on EntrySaveException {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = l10n.entryErrorAccountMissing;
      });
    }
  }

  /// "Same as yesterday" (FAST-12): all of yesterday's expenses ticked; untick any, then add.
  Future<void> _sameAsYesterday(List<TransactionRow> yesterday) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showModalBottomSheet<List<TransactionRow>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _YesterdaySheet(entries: yesterday),
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    setState(() => _saving = true);
    final repo = ref.read(transactionsRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ids = await repo.repeatMany(picked, day: _today());
      if (!mounted) return;
      // Several categories at once: check the month's total only.
      final warning = await budgetWarningAfterSave(
        ref,
        l10n,
        MoneyFormatter(Localizations.localeOf(context).languageCode),
        categoryId: null,
        day: _today(),
      );
      if (!mounted) return;
      context.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(savedWithWarning(l10n.sameAsYesterdayAdded(ids.length), warning)),
          // Undo snackbars close on their own (Flutter keeps snackbars with an action
          // open until dismissed by default).
          persist: false,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(label: l10n.entryUndo, onPressed: () => repo.deleteMany(ids)),
        ),
      );
    } on EntrySaveException {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = l10n.entryErrorAccountMissing;
      });
    }
  }

  void _moreDetails() => context.pushReplacement(
    AppRoutes.entryNew,
    extra: EntryPrefill(
      type: _type,
      amountText: _text,
      accountId: _account?.id,
      method: _method,
      category: _category,
      day: _day,
      note: _note.text,
    ),
  );

  Future<void> _pickAccount(List<AccountRow> accounts) async {
    final picked = await showOptionSheet<String>(context, [
      for (final a in accounts)
        (a.id, AccountIcon(AccountKind.of(a.type, a.provider), size: 32), a.name),
    ], _account?.id);
    if (picked == null || !mounted) return;
    final account = accounts.firstWhere((a) => a.id == picked);
    setState(() {
      _account = account;
      _method = defaultMethodFor(AccountKind.of(account.type, account.provider));
      _text = AmountKeypad.value(_text, _currency) == null ? '' : _text;
    });
  }

  Future<void> _pickCategory(AppLocalizations l10n) async {
    final profileId = ref.read(currentProfileIdProvider);
    if (profileId == null) return;
    final categories = await ref
        .read(categoriesDaoProvider)
        .watchPickable(profileId, _type.categoryKind!)
        .first;
    if (!mounted) return;
    // '' = uncategorized (null means the sheet was dismissed).
    final picked = await showOptionSheet<String>(context, [
      ('', null, l10n.entryUncategorized),
      for (final c in categories) (c.id, null, categoryLabel(l10n, c)),
    ], _category?.id ?? '');
    if (picked == null || !mounted) return;
    setState(() => _category = categories.where((c) => c.id == picked).firstOrNull);
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: _today(),
    );
    if (picked != null) setState(() => _day = picked);
  }

  String _dayLabel(AppLocalizations l10n, String locale) {
    final today = _today();
    if (_day == today) return l10n.entryToday;
    if (_day == today.subtract(const Duration(days: 1))) return l10n.entryYesterday;
    return DateFormat.MMMd(locale == 'ur' ? 'ur_PK' : 'en_PK').format(_day);
  }

  /// "Rs 1,500.5" while typing: grouped whole part, the decimals as typed.
  String _display(String locale) {
    final symbol = MoneyFormatter.symbolFor(_currency);
    if (_text.isEmpty) return '$symbol 0';
    final dot = _text.indexOf('.');
    final whole = dot < 0 ? _text : _text.substring(0, dot);
    final grouped = NumberFormat.decimalPattern(locale == 'ur' ? 'ur_PK' : 'en_PK')
        .format(int.parse(whole.isEmpty ? '0' : whole));
    return '$symbol $grouped${dot < 0 ? '' : _text.substring(dot)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final accountsAsync = ref.watch(accountBalancesProvider);
    final accounts = [for (final b in accountsAsync.value ?? const <AccountBalance>[]) b.account]
        .where((a) => a.archivedAt == null)
        .toList();

    if (accountsAsync.hasValue && accounts.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.quickAddTitle)),
        body: NoAccountsPrompt(onAdd: () => context.pushReplacement(AppRoutes.accountNew)),
      );
    }

    final favourites = ref.watch(repeatSuggestionsProvider(_type)).value ?? const [];
    final yesterday = _type == EntryType.expense
        ? ref
                  .watch(_yesterdayProvider(isoDate(_today().subtract(const Duration(days: 1)))))
                  .value ??
              const <TransactionRow>[]
        : const <TransactionRow>[];
    final fmt = MoneyFormatter(locale);
    final canSave = _loaded && !_saving && AmountKeypad.value(_text, _currency) != null;
    final display = _display(locale);
    final account = _account;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.quickAddTitle),
        actions: [TextButton(onPressed: _moreDetails, child: Text(l10n.quickAddMoreDetails))],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.gutterMobile,
                  vertical: AppSpace.s2,
                ),
                children: [
                  SegmentedButton<EntryType>(
                    segments: [
                      for (final t in [EntryType.expense, EntryType.income])
                        ButtonSegment(value: t, label: Text(l10n.entryType(t.name))),
                    ],
                    selected: {_type},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => _switchType(s.single),
                  ),
                  if (favourites.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      l10n.quickAddFavouritesLabel,
                      style: text.titleSmall?.copyWith(color: colors.inkMuted),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Wrap(
                      spacing: AppSpace.s2,
                      runSpacing: AppSpace.s2,
                      children: [
                        for (final f in favourites)
                          _FavouriteChip(
                            template: f.template,
                            fmt: fmt,
                            onTap: _saving ? null : () => _repeat(f.template),
                          ),
                      ],
                    ),
                  ],
                  if (yesterday.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s2),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ActionChip(
                        avatar: const Icon(Icons.content_copy),
                        label: Text(l10n.sameAsYesterday),
                        onPressed: _saving ? null : () => _sameAsYesterday(yesterday),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpace.s4),
                  TextField(
                    controller: _line,
                    onChanged: _onLine,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l10n.quickAddLineLabel,
                      hintText: l10n.quickAddLineHint,
                      prefixIcon: const Icon(Icons.short_text),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  Semantics(
                    liveRegion: true,
                    label: l10n.quickAddAmountSemantics(display),
                    excludeSemantics: true,
                    child: Directionality(
                      textDirection: TextDirection.ltr, // amounts read left to right
                      child: Text(
                        display,
                        textAlign: TextAlign.center,
                        style: text.displaySmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: _text.isEmpty ? colors.inkMuted : colors.ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppSpace.s2,
                    runSpacing: AppSpace.s2,
                    children: [
                      if (account != null)
                        ActionChip(
                          avatar: AccountIcon(
                            AccountKind.of(account.type, account.provider),
                            size: 24,
                          ),
                          label: Text(account.name),
                          onPressed: () => _pickAccount(accounts),
                        ),
                      ActionChip(
                        label: Text(
                          _category == null
                              ? l10n.entryUncategorized
                              : categoryLabel(l10n, _category!),
                        ),
                        onPressed: () => _pickCategory(l10n),
                      ),
                      ActionChip(label: Text(_dayLabel(l10n, locale)), onPressed: _pickDay),
                      if (!_noteOpen)
                        ActionChip(
                          avatar: const Icon(Icons.edit_note),
                          label: Text(l10n.quickAddNoteHint),
                          onPressed: () => setState(() => _noteOpen = true),
                        ),
                    ],
                  ),
                  if (_noteOpen) ...[
                    const SizedBox(height: AppSpace.s2),
                    TextField(
                      controller: _note,
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(labelText: l10n.entryNoteLabel),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: AppSpace.s2),
                    Text(_error!, style: text.bodyMedium?.copyWith(color: colors.danger)),
                  ],
                ],
              ),
            ),
            _Keypad(onKey: _press),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpace.gutterMobile,
                AppSpace.s2,
                AppSpace.gutterMobile,
                AppSpace.s4,
              ),
              child: FilledButton(
                onPressed: canSave ? _save : null,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                child: Text(l10n.entrySave),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A one-tap repeat entry: its note (or category) and amount.
class _FavouriteChip extends ConsumerWidget {
  const _FavouriteChip({required this.template, required this.fmt, required this.onTap});

  final TransactionRow template;
  final MoneyFormatter fmt;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final categoryId = template.categoryId;
    final category = categoryId == null ? null : ref.watch(_categoryProvider(categoryId)).value;
    final note = template.note?.trim();
    final label = note != null && note.isNotEmpty
        ? note
        : (category == null ? l10n.entryUncategorized : categoryLabel(l10n, category));
    final amount = fmt.format(
      Money.minor(template.amount, Currency.tryFromCode(template.currency) ?? Currency.pkr),
      hideZeroFraction: true,
    );
    return Semantics(
      button: true,
      label: l10n.quickAddFavouriteSemantics(label, amount),
      excludeSemantics: true,
      child: ActionChip(
        avatar: const Icon(Icons.replay),
        label: Text(l10n.quickAddFavourite(label, amount)),
        onPressed: onTap,
      ),
    );
  }
}

/// The profile's expenses on a given day (`YYYY-MM-DD`).
final _yesterdayProvider = FutureProvider.autoDispose.family<List<TransactionRow>, String>((
  ref,
  day,
) {
  final profileId = ref.watch(currentProfileIdProvider);
  if (profileId == null) return const [];
  return ref.watch(transactionsDaoProvider).entriesOn(profileId, day, TxnType.expense);
});

class _YesterdaySheet extends StatefulWidget {
  const _YesterdaySheet({required this.entries});

  final List<TransactionRow> entries;

  @override
  State<_YesterdaySheet> createState() => _YesterdaySheetState();
}

class _YesterdaySheetState extends State<_YesterdaySheet> {
  late final Set<String> _ticked = {for (final e in widget.entries) e.id};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final fmt = MoneyFormatter(Localizations.localeOf(context).languageCode);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.gutterMobile),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.sameAsYesterdayTitle, style: text.titleLarge),
                const SizedBox(height: AppSpace.s1),
                Text(
                  l10n.sameAsYesterdayBody,
                  style: text.bodyMedium?.copyWith(color: colors.inkMuted),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final e in widget.entries)
                  Consumer(
                    builder: (context, ref, _) {
                      final categoryId = e.categoryId;
                      final category = categoryId == null
                          ? null
                          : ref.watch(_categoryProvider(categoryId)).value;
                      final note = e.note?.trim();
                      final label = note != null && note.isNotEmpty
                          ? note
                          : (category == null
                                ? l10n.entryUncategorized
                                : categoryLabel(l10n, category));
                      final amount = fmt.format(
                        Money.minor(e.amount, Currency.tryFromCode(e.currency) ?? Currency.pkr),
                        hideZeroFraction: true,
                      );
                      return CheckboxListTile(
                        value: _ticked.contains(e.id),
                        onChanged: (on) =>
                            setState(() => on ?? false ? _ticked.add(e.id) : _ticked.remove(e.id)),
                        title: Text(label),
                        secondary: Text(amount, style: text.titleMedium),
                      );
                    },
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsetsDirectional.all(AppSpace.gutterMobile),
              child: FilledButton(
                onPressed: _ticked.isEmpty
                    ? null
                    : () => Navigator.of(context).pop([
                        for (final e in widget.entries)
                          if (_ticked.contains(e.id)) e,
                      ]),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSize.minTapTarget),
                ),
                child: Text(l10n.sameAsYesterdayAdd(_ticked.length)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final _categoryProvider = FutureProvider.autoDispose.family<CategoryRow?, String>(
  (ref, id) => ref.watch(categoriesDaoProvider).findById(id),
);

/// The app's own number pad: same layout in both languages (digits are always 0–9, left to
/// right, like phone dial pads), so Urdu keyboards and their digits don't get in the way.
class _Keypad extends StatelessWidget {
  const _Keypad({required this.onKey});

  final ValueChanged<KeypadKey> onKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    Widget key(KeypadKey k, Widget label, {String? semantics}) => Expanded(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpace.s1),
        child: Semantics(
          button: true,
          label: semantics,
          excludeSemantics: semantics != null,
          child: TextButton(
            onPressed: () => onKey(k),
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              textStyle: text.headlineSmall,
            ),
            child: label,
          ),
        ),
      ),
    );
    Widget digit(String d) => key(DigitKey(d), Text(d));

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.s2),
        child: Column(
          children: [
            Row(children: [digit('1'), digit('2'), digit('3')]),
            Row(children: [digit('4'), digit('5'), digit('6')]),
            Row(children: [digit('7'), digit('8'), digit('9')]),
            Row(
              children: [
                digit('00'),
                digit('0'),
                key(const DecimalKey(), const Text('.'), semantics: l10n.quickAddDecimal),
                key(
                  const BackspaceKey(),
                  const Icon(Icons.backspace_outlined),
                  semantics: l10n.quickAddBackspace,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
