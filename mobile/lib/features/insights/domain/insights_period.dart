import 'package:meta/meta.dart';

import '../../transactions/domain/entry_draft.dart';

/// The period Insights looks at (UX_FLOWS.md Flow 10). Custom ranges come later.
enum InsightsSpan { week, month, quarter, year }

/// One period: [span] containing [anchor]. Weeks start on Monday.
@immutable
class InsightsPeriod {
  const InsightsPeriod(this.span, this.start);

  factory InsightsPeriod.containing(InsightsSpan span, DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return InsightsPeriod(span, switch (span) {
      InsightsSpan.week => DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday)),
      InsightsSpan.month => DateTime(d.year, d.month),
      InsightsSpan.quarter => DateTime(d.year, ((d.month - 1) ~/ 3) * 3 + 1),
      InsightsSpan.year => DateTime(d.year),
    });
  }

  final InsightsSpan span;

  /// First day (local, midnight).
  final DateTime start;

  /// The day after the last day.
  DateTime get endExclusive => switch (span) {
    InsightsSpan.week => DateTime(start.year, start.month, start.day + 7),
    InsightsSpan.month => DateTime(start.year, start.month + 1),
    InsightsSpan.quarter => DateTime(start.year, start.month + 3),
    InsightsSpan.year => DateTime(start.year + 1),
  };

  DateTime get last => DateTime(endExclusive.year, endExclusive.month, endExclusive.day - 1);

  String get from => isoDate(start);
  String get to => isoDate(last);

  InsightsPeriod get previous =>
      InsightsPeriod.containing(span, DateTime(start.year, start.month, start.day - 1));
  InsightsPeriod get next => InsightsPeriod.containing(span, endExclusive);

  bool contains(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return !d.isBefore(start) && d.isBefore(endExclusive);
  }

  /// Trend buckets: days of a week, 7-day blocks of a month (1–7, 8–14, ...), months of a
  /// quarter or year. Each bucket is [first, endExclusive).
  List<({DateTime first, DateTime endExclusive})> get buckets {
    final out = <({DateTime first, DateTime endExclusive})>[];
    var cursor = start;
    while (cursor.isBefore(endExclusive)) {
      final next = switch (span) {
        InsightsSpan.week => DateTime(cursor.year, cursor.month, cursor.day + 1),
        InsightsSpan.month => DateTime(cursor.year, cursor.month, cursor.day + 7),
        InsightsSpan.quarter || InsightsSpan.year => DateTime(cursor.year, cursor.month + 1),
      };
      out.add((first: cursor, endExclusive: next.isAfter(endExclusive) ? endExclusive : next));
      cursor = next;
    }
    return out;
  }

  @override
  bool operator ==(Object other) =>
      other is InsightsPeriod && other.span == span && other.start == start;

  @override
  int get hashCode => Object.hash(span, start);
}

/// Sums daily totals (`YYYY-MM-DD` → minor units) into [period]'s buckets.
List<int> bucketTotals(InsightsPeriod period, Map<String, int> byDay) => [
  for (final b in period.buckets)
    byDay.entries
        .where((e) {
          final d = DateTime.parse(e.key);
          return !d.isBefore(b.first) && d.isBefore(b.endExclusive);
        })
        .fold(0, (sum, e) => sum + e.value),
];
