import 'package:meta/meta.dart';

/// One entry as written to CSV (DASH-08). Built by the exporter from Drift rows; all text is
/// already in the app language.
@immutable
class CsvEntry {
  const CsvEntry({
    required this.date,
    required this.type,
    required this.amount,
    required this.currency,
    required this.account,
    this.toAccount = '',
    this.category = '',
    this.method = '',
    this.purpose = '',
    this.note = '',
    this.counterparty = '',
    this.tags = const [],
  });

  /// `YYYY-MM-DD`.
  final String date;
  final String type;

  /// Plain decimal in major units, e.g. `1500.00` or `-25.50` (adjustments are signed).
  final String amount;
  final String currency;
  final String account;
  final String toAccount;
  final String category;
  final String method;
  final String purpose;
  final String note;
  final String counterparty;
  final List<String> tags;
}

/// Writes entries as CSV (RFC 4180): comma-separated, CRLF line ends, fields quoted when they
/// hold a comma, quote or line break. Starts with a UTF-8 byte-order mark so spreadsheet apps
/// show Urdu correctly. Text cells that a spreadsheet would run as a formula (=, +, -, @, tab,
/// carriage return) get a leading apostrophe; the amount column is a plain number and is left
/// as it is. Made on the device; only the person decides where the file goes.
abstract final class CsvExport {
  static const bom = '﻿';

  static String build(List<String> header, List<CsvEntry> entries) {
    final out = StringBuffer(bom)..write(_row(header.map(_text)));
    for (final e in entries) {
      out.write(
        _row([
          e.date,
          _text(e.type),
          e.amount,
          e.currency,
          _text(e.account),
          _text(e.toAccount),
          _text(e.category),
          _text(e.method),
          _text(e.purpose),
          _text(e.note),
          _text(e.counterparty),
          _text(e.tags.join(', ')),
        ]),
      );
    }
    return out.toString();
  }

  static String _row(Iterable<String> cells) => '${cells.map(_quote).join(',')}\r\n';

  static String _quote(String v) =>
      RegExp('[",\r\n]').hasMatch(v) ? '"${v.replaceAll('"', '""')}"' : v;

  /// Neutralises spreadsheet formulas in free text (CSV injection).
  static String _text(String v) => v.isNotEmpty && '=+-@\t\r'.contains(v[0]) ? "'$v" : v;
}
