import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/spacing.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/daos/transaction_query.dart';
import '../../../core/db/tables/ledger_enums.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_formatter.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/presentation/category_label.dart';
import '../domain/entry_draft.dart';
import '../domain/entry_search.dart';
import '../domain/tag_text.dart';

/// Opens the filters and returns the chosen ones (search text untouched), or null if dismissed.
Future<TransactionQuery?> showFilterSheet(
  BuildContext context, {
  required TransactionQuery current,
  required List<AccountRow> accounts,
  required List<CategoryRow> categories,
  required DateTime today,
}) => showModalBottomSheet<TransactionQuery>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) =>
      _FilterSheet(current: current, accounts: accounts, categories: categories, today: today),
);

enum _DatePreset { any, thisMonth, lastMonth, custom }

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.current,
    required this.accounts,
    required this.categories,
    required this.today,
  });

  final TransactionQuery current;
  final List<AccountRow> accounts;
  final List<CategoryRow> categories;
  final DateTime today;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late TransactionQuery _q = widget.current;
  late final _min = TextEditingController(text: _amountText(widget.current.minAmount));
  late final _max = TextEditingController(text: _amountText(widget.current.maxAmount));
  late final _tag = TextEditingController(text: widget.current.tag ?? '');

  static String _amountText(int? minor) =>
      minor == null ? '' : MoneyFormatter.plain(Money.minor(minor, Currency.pkr));

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    _tag.dispose();
    super.dispose();
  }

  _DatePreset get _preset {
    if (_q.from == null && _q.to == null) return _DatePreset.any;
    final m = monthRange(widget.today);
    if (_q.from == m.from && _q.to == m.to) return _DatePreset.thisMonth;
    final l = monthRange(DateTime(widget.today.year, widget.today.month - 1));
    if (_q.from == l.from && _q.to == l.to) return _DatePreset.lastMonth;
    return _DatePreset.custom;
  }

  Future<void> _pickPreset(_DatePreset p) async {
    switch (p) {
      case _DatePreset.any:
        setState(() => _q = _q.copyWith(from: null, to: null));
      case _DatePreset.thisMonth:
        final m = monthRange(widget.today);
        setState(() => _q = _q.copyWith(from: m.from, to: m.to));
      case _DatePreset.lastMonth:
        final m = monthRange(DateTime(widget.today.year, widget.today.month - 1));
        setState(() => _q = _q.copyWith(from: m.from, to: m.to));
      case _DatePreset.custom:
        final range = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2000),
          lastDate: widget.today,
        );
        if (range != null) {
          setState(() => _q = _q.copyWith(from: isoDate(range.start), to: isoDate(range.end)));
        }
    }
  }

  static Set<T> _toggle<T>(Set<T> set, T value, bool on) =>
      on ? {...set, value} : ({...set}..remove(value));

  /// Amount bounds are typed in rupees; a bad number is ignored rather than blocking.
  int? _parseAmount(String text) {
    if (text.trim().isEmpty) return null;
    final m = Money.tryParse(text, Currency.pkr);
    return m == null || m.isNegative ? null : m.minor;
  }

  void _apply() {
    final tag = TagText.normalise(_tag.text);
    Navigator.of(context).pop(
      _q.copyWith(minAmount: _parseAmount(_min.text), maxAmount: _parseAmount(_max.text), tag: tag),
    );
  }

  Widget _section(String title, Widget child) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: text.titleSmall)),
          const SizedBox(height: AppSpace.s2),
          child,
        ],
      ),
    );
  }

  Widget _chips(List<Widget> chips) =>
      Wrap(spacing: AppSpace.s2, runSpacing: AppSpace.s2, children: chips);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final dates = DateFormat.yMMMd(locale == 'ur' ? 'ur_PK' : 'en_PK');
    final preset = _preset;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.gutterMobile),
              children: [
                _section(
                  l10n.filterTypeLabel,
                  _chips([
                    for (final t in [TxnType.expense, TxnType.income, TxnType.transfer])
                      FilterChip(
                        label: Text(l10n.entryType(t.name)),
                        selected: _q.types.contains(t),
                        onSelected: (on) =>
                            setState(() => _q = _q.copyWith(types: _toggle(_q.types, t, on))),
                      ),
                  ]),
                ),
                _section(
                  l10n.entryDateLabel,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _chips([
                        for (final (p, label) in [
                          (_DatePreset.any, l10n.filterDateAny),
                          (_DatePreset.thisMonth, l10n.filterThisMonth),
                          (_DatePreset.lastMonth, l10n.filterLastMonth),
                          (_DatePreset.custom, l10n.filterCustomRange),
                        ])
                          ChoiceChip(
                            label: Text(label),
                            selected: preset == p,
                            onSelected: (_) => _pickPreset(p),
                          ),
                      ]),
                      if (preset == _DatePreset.custom && _q.from != null && _q.to != null)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(top: AppSpace.s2),
                          child: Text(
                            '${dates.format(DateTime.parse(_q.from!))} – '
                            '${dates.format(DateTime.parse(_q.to!))}',
                          ),
                        ),
                    ],
                  ),
                ),
                if (widget.accounts.isNotEmpty)
                  _section(
                    l10n.accountsTitle,
                    _chips([
                      for (final a in widget.accounts)
                        FilterChip(
                          label: Text(a.name),
                          selected: _q.accountIds.contains(a.id),
                          onSelected: (on) => setState(
                            () => _q = _q.copyWith(accountIds: _toggle(_q.accountIds, a.id, on)),
                          ),
                        ),
                    ]),
                  ),
                _section(
                  l10n.filterCategoriesLabel,
                  _chips([
                    FilterChip(
                      label: Text(l10n.entryUncategorized),
                      selected: _q.uncategorized,
                      onSelected: (on) => setState(() => _q = _q.copyWith(uncategorized: on)),
                    ),
                    for (final c in widget.categories)
                      FilterChip(
                        label: Text(categoryLabel(l10n, c)),
                        selected: _q.categoryIds.contains(c.id),
                        onSelected: (on) => setState(
                          () => _q = _q.copyWith(categoryIds: _toggle(_q.categoryIds, c.id, on)),
                        ),
                      ),
                  ]),
                ),
                _section(
                  l10n.filterMethodsLabel,
                  _chips([
                    for (final m in PayMethod.values)
                      FilterChip(
                        label: Text(l10n.payMethod(m.name)),
                        selected: _q.methods.contains(m),
                        onSelected: (on) =>
                            setState(() => _q = _q.copyWith(methods: _toggle(_q.methods, m, on))),
                      ),
                  ]),
                ),
                _section(
                  l10n.entryAmountLabel,
                  Wrap(
                    spacing: AppSpace.s4,
                    runSpacing: AppSpace.s4,
                    children: [
                      for (final (controller, label) in [
                        (_min, l10n.filterAmountMin),
                        (_max, l10n.filterAmountMax),
                      ])
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 180),
                          child: TextField(
                            controller: controller,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: label,
                              prefixText: '${MoneyFormatter.symbolFor(Currency.pkr)} ',
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _section(
                  l10n.filterTagLabel,
                  TextField(
                    controller: _tag,
                    decoration: InputDecoration(labelText: l10n.filterTagLabel),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsetsDirectional.all(AppSpace.gutterMobile),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(_q.onlyText),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(AppSize.minTapTarget),
                      ),
                      child: Text(l10n.filterClearAll),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s4),
                  Expanded(
                    child: FilledButton(
                      onPressed: _apply,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(AppSize.minTapTarget),
                      ),
                      child: Text(l10n.filterShowResults),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
