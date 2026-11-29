import 'package:drift/drift.dart';
import 'package:meta/meta.dart';

import '../app_database.dart';
import '../tables/ledger_enums.dart';
import '../tables/transactions.dart';

part 'insights_dao.g.dart';

/// One row of a grouped total: a key (category id, method, purpose, place...), the sum in
/// minor units and how many entries.
@immutable
class GroupTotal {
  const GroupTotal(this.key, this.minor, this.count);

  final String? key;
  final int minor;
  final int count;

  @override
  String toString() => 'GroupTotal($key, $minor, $count)';
}

/// Aggregates for Insights (DASH-02 to DASH-06): SQL over the profile's live rows for an
/// inclusive `YYYY-MM-DD` range in one currency. Expenses only, unless noted; transfers and
/// adjustments are never spending or income. Every query can be watched.
@DriftAccessor(tables: [Transactions])
class InsightsDao extends DatabaseAccessor<AppDatabase> with _$InsightsDaoMixin {
  InsightsDao(super.attachedDatabase);

  static const _live =
      'profile_id = ?1 AND deleted_at IS NULL AND currency = ?2 AND occurred_on BETWEEN ?3 AND ?4';

  List<Variable> _vars(String profileId, String currency, String from, String to) => [
    Variable.withString(profileId),
    Variable.withString(currency),
    Variable.withString(from),
    Variable.withString(to),
  ];

  Selectable<GroupTotal> _grouped(
    String keySql,
    String profileId,
    String currency,
    String from,
    String to, {
    String where = "type = 'expense'",
    String order = 'total DESC',
  }) => customSelect(
    'SELECT $keySql AS k, SUM(amount) AS total, COUNT(*) AS n FROM transactions '
    'WHERE $_live AND $where GROUP BY k ORDER BY $order, k',
    variables: _vars(profileId, currency, from, to),
    readsFrom: {transactions},
  ).map((r) => GroupTotal(r.readNullable<String>('k'), r.read<int>('total'), r.read<int>('n')));

  /// Spending by category, largest first (null key = uncategorised) (DASH-02).
  Selectable<GroupTotal> byCategory(String profileId, String currency, String from, String to) =>
      _grouped('category_id', profileId, currency, from, to);

  /// Spent / saved / given (DASH-05): expenses by `purpose`.
  Selectable<GroupTotal> byPurpose(String profileId, String currency, String from, String to) =>
      _grouped('purpose', profileId, currency, from, to);

  /// By payment method (DASH-06); own method names ("Meezan app") are their own rows.
  Selectable<GroupTotal> byMethod(String profileId, String currency, String from, String to) =>
      _grouped(
        "CASE WHEN method = 'other' AND method_label IS NOT NULL "
        "THEN 'label:' || method_label ELSE method END",
        profileId,
        currency,
        from,
        to,
      );

  /// Where money goes most often (DASH-03): grouped by who/where, else the note (case and
  /// outer spaces ignored), entries with neither left out. [byCount] ranks by how often.
  Selectable<GroupTotal> topPlaces(
    String profileId,
    String currency,
    String from,
    String to, {
    required bool byCount,
    int limit = 5,
  }) => customSelect(
    '''
SELECT lower(trim(COALESCE(NULLIF(trim(counterparty), ''), NULLIF(trim(note), '')))) AS k,
  MAX(COALESCE(NULLIF(trim(counterparty), ''), trim(note))) AS label,
  SUM(amount) AS total, COUNT(*) AS n
FROM transactions
WHERE $_live AND type = 'expense'
  AND COALESCE(NULLIF(trim(counterparty), ''), NULLIF(trim(note), '')) IS NOT NULL
GROUP BY k ORDER BY ${byCount ? 'n DESC, total DESC' : 'total DESC, n DESC'}, k LIMIT $limit''',
    variables: _vars(profileId, currency, from, to),
    readsFrom: {transactions},
  ).map((r) => GroupTotal(r.read<String>('label'), r.read<int>('total'), r.read<int>('n')));

  /// Daily income and expense totals (DASH-04), bucketed in Dart.
  Selectable<({String day, TxnType type, int minor})> daily(
    String profileId,
    String currency,
    String from,
    String to,
  ) =>
      customSelect(
        'SELECT occurred_on, type, SUM(amount) AS total FROM transactions '
        "WHERE $_live AND type IN ('income', 'expense') GROUP BY occurred_on, type",
        variables: _vars(profileId, currency, from, to),
        readsFrom: {transactions},
      ).map(
        (r) => (
          day: r.read<String>('occurred_on'),
          type: TxnType.values.byName(r.read<String>('type')),
          minor: r.read<int>('total'),
        ),
      );
}
