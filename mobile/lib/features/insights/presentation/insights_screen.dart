import 'package:drift/drift.dart' show Selectable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/tokens/chart_colors.dart';
import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/daos/insights_dao.dart';
import '../../../core/db/daos/transaction_query.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/db/tables/ledger_enums.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_formatter.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/domain/accounts_providers.dart';
import '../../budgets/domain/budgets_providers.dart';
import '../../categories/presentation/category_label.dart';
import '../../transactions/domain/entry_search.dart';
import '../../transactions/presentation/activity_screen.dart';
import '../domain/insights_period.dart';

/// What Insights shows for one period, all live from Drift.
typedef _Q = ({String profileId, String currency, String from, String to});

class _PeriodController extends Notifier<InsightsPeriod> {
  @override
  InsightsPeriod build() => InsightsPeriod.containing(InsightsSpan.month, DateTime.now());

  // ignore: use_setters_to_change_properties
  void set(InsightsPeriod period) => state = period;
}

final _periodProvider = NotifierProvider<_PeriodController, InsightsPeriod>(_PeriodController.new);

final _queryProvider = Provider.autoDispose<_Q?>((ref) {
  final profileId = ref.watch(currentProfileIdProvider);
  if (profileId == null) return null;
  final currency = ref.watch(profileCurrencyProvider).value ?? Currency.pkr;
  final p = ref.watch(_periodProvider);
  return (profileId: profileId, currency: currency.code, from: p.from, to: p.to);
});

StreamProvider<List<GroupTotal>> _grouped(
  Selectable<GroupTotal> Function(InsightsDao dao, _Q q) query,
) => StreamProvider.autoDispose<List<GroupTotal>>((ref) {
  final q = ref.watch(_queryProvider);
  if (q == null) return Stream.value(const []);
  return query(ref.watch(insightsDaoProvider), q).watch();
});

final _byCategory = _grouped((d, q) => d.byCategory(q.profileId, q.currency, q.from, q.to));
final _byPurpose = _grouped((d, q) => d.byPurpose(q.profileId, q.currency, q.from, q.to));
final _byMethod = _grouped((d, q) => d.byMethod(q.profileId, q.currency, q.from, q.to));
final _topByAmount = _grouped(
  (d, q) => d.topPlaces(q.profileId, q.currency, q.from, q.to, byCount: false),
);
final _topByCount = _grouped(
  (d, q) => d.topPlaces(q.profileId, q.currency, q.from, q.to, byCount: true),
);
final _daily = StreamProvider.autoDispose<List<({String day, TxnType type, int minor})>>((ref) {
  final q = ref.watch(_queryProvider);
  if (q == null) return Stream.value(const []);
  return ref.watch(insightsDaoProvider).daily(q.profileId, q.currency, q.from, q.to).watch();
});

class _RankController extends Notifier<bool> {
  @override
  bool build() => false;

  // ignore: use_setters_to_change_properties
  void set(bool byCount) => state = byCount;
}

/// Top places ranked by how often (true) or by amount (false).
final _topByCountProvider = NotifierProvider<_RankController, bool>(_RankController.new);

/// Whole percent of [part] in [whole], rounded half up; integer maths only.
int percentOf(int part, int whole) => whole <= 0 ? 0 : (part * 200 + whole) ~/ (whole * 2);

/// Insights (DASH-02 to DASH-06): spent / saved / given, money in and out over time, spending
/// by category (tap to see those entries), where money goes most often, and by payment method.
/// Charts are plain widgets (bars), so they follow RTL and text scaling, and every mark has
/// its figures written beside it.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).languageCode;
    final intl = locale == 'ur' ? 'ur_PK' : 'en_PK';
    final period = ref.watch(_periodProvider);
    final currency = ref.watch(profileCurrencyProvider).value ?? Currency.pkr;
    final fmt = MoneyFormatter(locale);
    String m(int minor) => fmt.format(Money.minor(minor, currency), hideZeroFraction: true);

    final label = switch (period.span) {
      InsightsSpan.week =>
        '${DateFormat.MMMd(intl).format(period.start)} – ${DateFormat.MMMd(intl).format(period.last)}',
      InsightsSpan.month => DateFormat.yMMMM(intl).format(period.start),
      InsightsSpan.quarter => DateFormat.yQQQ(intl).format(period.start),
      InsightsSpan.year => DateFormat.y(intl).format(period.start),
    };
    final purposes = ref.watch(_byPurpose).value ?? const <GroupTotal>[];
    final spentTotal = purposes.fold(0, (s, g) => s + g.minor);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.insightsTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.all(AppSpace.gutterMobile),
          children: [
            SegmentedButton<InsightsSpan>(
              segments: [
                for (final s in InsightsSpan.values)
                  ButtonSegment(value: s, label: Text(l10n.insightsSpan(s.name))),
              ],
              selected: {period.span},
              showSelectedIcon: false,
              onSelectionChanged: (s) => ref
                  .read(_periodProvider.notifier)
                  .set(InsightsPeriod.containing(s.single, DateTime.now())),
            ),
            const SizedBox(height: AppSpace.s2),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  tooltip: l10n.insightsPrevious,
                  onPressed: () => ref.read(_periodProvider.notifier).set(period.previous),
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(label, style: text.titleMedium, textAlign: TextAlign.center),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  tooltip: l10n.insightsNext,
                  onPressed: period.contains(DateTime.now())
                      ? null
                      : () => ref.read(_periodProvider.notifier).set(period.next),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            _Card(
              title: l10n.insightsSplitTitle,
              child: spentTotal == 0
                  ? _Empty(l10n.insightsEmpty)
                  : _Split(groups: purposes, total: spentTotal, money: m),
            ),
            const SizedBox(height: AppSpace.s4),
            _Card(
              title: l10n.insightsTrend,
              child: _Trend(period: period, money: m, intl: intl),
            ),
            const SizedBox(height: AppSpace.s4),
            _Card(
              title: l10n.budgetsByCategory,
              child: _ByCategory(period: period, money: m),
            ),
            const SizedBox(height: AppSpace.s4),
            _Card(
              title: l10n.insightsTopPlaces,
              child: _TopPlaces(money: m),
            ),
            const SizedBox(height: AppSpace.s4),
            _Card(
              title: l10n.insightsByMethod,
              child: _ByMethod(money: m),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text(title, style: text.titleMedium)),
            const SizedBox(height: AppSpace.s4),
            child,
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.of(context).inkMuted),
  );
}

/// A swatch: a small square of a series colour, beside the text that names it.
class _Swatch extends StatelessWidget {
  const _Swatch(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
  );
}

/// Spent / saved / given (DASH-05): a thin split bar, then one row per part with its figures.
class _Split extends StatelessWidget {
  const _Split({required this.groups, required this.total, required this.money});

  final List<GroupTotal> groups;
  final int total;
  final String Function(int) money;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final series = ChartColors.of(context).series;
    final colors = AppColors.of(context);
    // Fixed order and colour per purpose, whatever the amounts.
    const order = [PurposeType.spend, PurposeType.save, PurposeType.give];
    final byKey = {for (final g in groups) g.key: g.minor};
    final parts = [
      for (final (i, p) in order.indexed)
        if ((byKey[p.name] ?? 0) > 0) (purpose: p, minor: byKey[p.name]!, color: series[i]),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  for (final (i, part) in parts.indexed) ...[
                    if (i > 0) Container(width: 2, color: colors.surface),
                    Expanded(
                      // Per-mille keeps flex small whatever the amounts.
                      flex: (part.minor * 1000 ~/ total).clamp(1, 1000),
                      child: ColoredBox(color: part.color),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        for (final part in parts)
          Semantics(
            label: l10n.insightsRowSemantics(
              l10n.insightsPurpose(part.purpose.name),
              money(part.minor),
              percentOf(part.minor, total),
            ),
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(bottom: AppSpace.s2),
              child: Row(
                children: [
                  _Swatch(part.color),
                  const SizedBox(width: AppSpace.s2),
                  // Side by side when it fits; with large text the figures wrap below.
                  Expanded(
                    child: OverflowBar(
                      alignment: MainAxisAlignment.spaceBetween,
                      spacing: AppSpace.s4,
                      children: [
                        Text(l10n.insightsPurpose(part.purpose.name), style: text.bodyLarge),
                        Text(
                          '${money(part.minor)}  ${percentOf(part.minor, total)}%',
                          style: text.bodyLarge?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A ranked row: name and figure on one line, a thin bar below on a shared baseline.
class _RankedRow extends StatelessWidget {
  const _RankedRow({
    required this.name,
    required this.figure,
    required this.fraction,
    required this.semantics,
    this.onTap,
  });

  final String name;
  final String figure;
  final double fraction;
  final String semantics;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final series = ChartColors.of(context).series;
    final row = Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpace.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            spacing: AppSpace.s4,
            children: [
              Text(name, style: text.bodyLarge),
              Text(
                figure,
                style: text.bodyMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s1),
          Stack(
            children: [
              Container(
                height: 8,
                decoration: BoxDecoration(
                  color: colors.surfaceSunken,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: fraction.clamp(0.0, 1.0),
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: series[0],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return Semantics(
      button: onTap != null,
      label: semantics,
      excludeSemantics: true,
      child: onTap == null
          ? row
          : InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSize.minTapTarget),
                child: row,
              ),
            ),
    );
  }
}

/// Spending by category (DASH-02): ranked bars, top 7 and "Other". Tap one for its entries.
class _ByCategory extends ConsumerWidget {
  const _ByCategory({required this.period, required this.money});

  final InsightsPeriod period;
  final String Function(int) money;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = ref.watch(_byCategory).value ?? const <GroupTotal>[];
    final categories = ref.watch(visibleCategoriesProvider).value ?? const <String, CategoryRow>{};
    final total = groups.fold(0, (s, g) => s + g.minor);
    if (total == 0) return _Empty(l10n.insightsEmpty);
    final shown = groups.take(7).toList();
    final rest = groups.skip(7).fold(0, (s, g) => s + g.minor);
    final top = groups.first.minor;

    void open(String? categoryId) {
      final query = ref.read(entryQueryProvider.notifier);
      query.setFilters(
        TransactionQuery(
          from: period.from,
          to: period.to,
          types: const {TxnType.expense},
          categoryIds: {?categoryId},
          uncategorized: categoryId == null,
        ),
      );
      context.push(AppRoutes.activity);
    }

    String name(String? id) {
      final c = id == null ? null : categories[id];
      return c == null ? l10n.entryUncategorized : categoryLabel(l10n, c);
    }

    return Column(
      children: [
        for (final g in shown)
          _RankedRow(
            name: name(g.key),
            figure: '${money(g.minor)}  ${percentOf(g.minor, total)}%',
            fraction: g.minor / top,
            semantics: l10n.insightsRowSemantics(
              name(g.key),
              money(g.minor),
              percentOf(g.minor, total),
            ),
            onTap: () => open(g.key),
          ),
        if (rest > 0)
          _RankedRow(
            name: l10n.insightsOther,
            figure: '${money(rest)}  ${percentOf(rest, total)}%',
            fraction: rest / top,
            semantics: l10n.insightsRowSemantics(
              l10n.insightsOther,
              money(rest),
              percentOf(rest, total),
            ),
          ),
      ],
    );
  }
}

/// Where money goes most often (DASH-03): top 5 places/notes by amount or by how often.
class _TopPlaces extends ConsumerWidget {
  const _TopPlaces({required this.money});

  final String Function(int) money;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final byCount = ref.watch(_topByCountProvider);
    final groups = ref.watch(byCount ? _topByCount : _topByAmount).value ?? const <GroupTotal>[];
    final top = groups.isEmpty ? 1 : (byCount ? groups.first.count : groups.first.minor);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(l10n.insightsByAmount)),
              ButtonSegment(value: true, label: Text(l10n.insightsByCount)),
            ],
            selected: {byCount},
            showSelectedIcon: false,
            onSelectionChanged: (s) => ref.read(_topByCountProvider.notifier).set(s.single),
          ),
        ),
        const SizedBox(height: AppSpace.s2),
        if (groups.isEmpty)
          _Empty(l10n.insightsEmpty)
        else
          for (final g in groups)
            _RankedRow(
              name: g.key ?? '',
              figure: '${money(g.minor)}  ${l10n.insightsTimes(g.count)}',
              fraction: (byCount ? g.count : g.minor) / top,
              semantics: '${g.key ?? ''}, ${money(g.minor)}, ${l10n.insightsTimes(g.count)}',
            ),
      ],
    );
  }
}

/// By payment method (DASH-06): ranked bars; own method names have their own rows.
class _ByMethod extends ConsumerWidget {
  const _ByMethod({required this.money});

  final String Function(int) money;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = ref.watch(_byMethod).value ?? const <GroupTotal>[];
    final total = groups.fold(0, (s, g) => s + g.minor);
    if (total == 0) return _Empty(l10n.insightsEmpty);
    String name(String? key) {
      if (key == null) return '';
      if (key.startsWith('label:')) return key.substring('label:'.length);
      final method = PayMethod.values.where((m) => m.dbValue == key).firstOrNull;
      return method == null ? key : l10n.payMethod(method.name);
    }

    return Column(
      children: [
        for (final g in groups)
          _RankedRow(
            name: name(g.key),
            figure: '${money(g.minor)}  ${percentOf(g.minor, total)}%',
            fraction: g.minor / groups.first.minor,
            semantics: l10n.insightsRowSemantics(
              name(g.key),
              money(g.minor),
              percentOf(g.minor, total),
            ),
          ),
      ],
    );
  }
}

/// Money in and out over the period (DASH-04): two bars per bucket on one axis, a legend,
/// and each bucket's figures for screen readers.
class _Trend extends ConsumerWidget {
  const _Trend({required this.period, required this.money, required this.intl});

  final InsightsPeriod period;
  final String Function(int) money;
  final String intl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final series = ChartColors.of(context).series;
    final rows = ref.watch(_daily).value ?? const <({String day, TxnType type, int minor})>[];
    final income = bucketTotals(period, {
      for (final r in rows)
        if (r.type == TxnType.income) r.day: r.minor,
    });
    final expense = bucketTotals(period, {
      for (final r in rows)
        if (r.type == TxnType.expense) r.day: r.minor,
    });
    final maxValue = [...income, ...expense].fold(0, (a, b) => a > b ? a : b);
    final buckets = period.buckets;

    String bucketLabel(({DateTime first, DateTime endExclusive}) b) => switch (period.span) {
      InsightsSpan.week => DateFormat.E(intl).format(b.first),
      InsightsSpan.month =>
        '${b.first.day}–${b.endExclusive.subtract(const Duration(hours: 1)).day}',
      InsightsSpan.quarter || InsightsSpan.year => DateFormat.MMM(intl).format(b.first),
    };

    Widget legend(Color c, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Swatch(c),
        const SizedBox(width: AppSpace.s1),
        Text(label, style: text.bodySmall),
      ],
    );

    if (maxValue == 0) return _Empty(l10n.insightsEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpace.s4,
          children: [legend(series[0], l10n.homeMoneyIn), legend(series[1], l10n.homeMoneyOut)],
        ),
        const SizedBox(height: AppSpace.s4),
        SizedBox(
          height: 140,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, b) in buckets.indexed)
                Expanded(
                  child: Semantics(
                    label: l10n.insightsTrendSemantics(
                      bucketLabel(b),
                      money(income[i]),
                      money(expense[i]),
                    ),
                    excludeSemantics: true,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (final (j, v) in [income[i], expense[i]].indexed) ...[
                                  if (j > 0) const SizedBox(width: 2),
                                  Expanded(
                                    child: FractionallySizedBox(
                                      heightFactor: v / maxValue,
                                      alignment: Alignment.bottomCenter,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: series[j],
                                          borderRadius: const BorderRadius.vertical(
                                            top: Radius.circular(4),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Container(height: 1, color: colors.border),
                          const SizedBox(height: AppSpace.s1),
                          Text(
                            bucketLabel(b),
                            style: text.labelSmall?.copyWith(color: colors.inkMuted),
                            maxLines: 1,
                            overflow: TextOverflow.fade,
                            softWrap: false,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s2),
        Text(
          '${l10n.homeMoneyIn}: ${money(income.fold(0, (a, b) => a + b))}   '
          '${l10n.homeMoneyOut}: ${money(expense.fold(0, (a, b) => a + b))}',
          style: text.bodyMedium,
        ),
      ],
    );
  }
}
