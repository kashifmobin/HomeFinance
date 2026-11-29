import 'dart:io';

import 'package:drift/drift.dart' show BooleanExpressionOperators, OrderingTerm;

import '../../../core/db/app_database.dart';
import '../../../core/db/daos/transaction_query.dart';
import '../../../core/db/tables/ledger_enums.dart';
import '../../../core/money/currency.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/presentation/category_label.dart';
import '../domain/csv_export.dart';

/// Periods offered for export (DASH-08, partial: CSV; PDF later).
enum ExportPeriod { thisMonth, lastMonth, thisYear, all }

/// Inclusive `YYYY-MM-DD` range for [period] around [today]; null bounds for everything.
({String? from, String? to}) exportRange(ExportPeriod period, DateTime today) {
  String d(DateTime x) =>
      '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
  return switch (period) {
    ExportPeriod.thisMonth => (
      from: d(DateTime(today.year, today.month)),
      to: d(DateTime(today.year, today.month + 1, 0)),
    ),
    ExportPeriod.lastMonth => (
      from: d(DateTime(today.year, today.month - 1)),
      to: d(DateTime(today.year, today.month, 0)),
    ),
    ExportPeriod.thisYear => (from: d(DateTime(today.year)), to: d(DateTime(today.year, 12, 31))),
    ExportPeriod.all => (from: null, to: null),
  };
}

/// "1500.00", "-25.50": plain major units with every decimal, for spreadsheets.
String csvAmount(int minor, Currency currency) {
  final per = currency.minorPerMajor;
  final abs = minor.abs();
  final sign = minor < 0 ? '-' : '';
  if (currency.minorDigits == 0) return '$sign$abs';
  return '$sign${abs ~/ per}.${(abs % per).toString().padLeft(currency.minorDigits, '0')}';
}

/// Builds the CSV file for the signed-in profile's live entries in a period, oldest first,
/// with names in the app language. Written to [dir]; returns the file, or null when there is
/// nothing to export.
class ExportService {
  ExportService(this._db);

  final AppDatabase _db;

  Future<File?> exportCsv({
    required String profileId,
    required ExportPeriod period,
    required DateTime today,
    required AppLocalizations l10n,
    required Directory dir,
  }) async {
    final range = exportRange(period, today);
    final rows = (await _db.transactionsDao.search(
      profileId,
      TransactionQuery(from: range.from, to: range.to),
      limit: 1 << 30,
    )).reversed.toList();
    if (rows.isEmpty) return null;

    final accounts = {
      for (final b in await _db.accountsDao.watchBalances(profileId).first) b.account.id: b.account,
    };
    final categories = {
      for (final c in await _db.categoriesDao.watchVisible(profileId).first) c.id: c,
    };
    final tags = <String, List<String>>{};
    for (final t
        in await (_db.select(_db.transactionTags)
              ..where((t) => t.profileId.equals(profileId) & t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.tag)]))
            .get()) {
      (tags[t.transactionId] ??= []).add(t.tag);
    }

    String type(TxnType t) =>
        t == TxnType.adjustment ? l10n.activityAdjustment : l10n.entryType(t.name);
    String method(TransactionRow r) => r.method == PayMethod.other && r.methodLabel != null
        ? r.methodLabel!
        : l10n.payMethod(r.method.name);

    final entries = [
      for (final r in rows)
        CsvEntry(
          date: r.occurredOn,
          type: type(r.type),
          amount: csvAmount(r.amount, Currency.tryFromCode(r.currency) ?? Currency.pkr),
          currency: r.currency,
          account: accounts[r.accountId]?.name ?? '',
          toAccount: r.toAccountId == null ? '' : accounts[r.toAccountId]?.name ?? '',
          category: switch (r.categoryId) {
            null => '',
            final id => categories[id] == null ? '' : categoryLabel(l10n, categories[id]!),
          },
          method: method(r),
          purpose: r.type == TxnType.expense ? l10n.insightsPurpose(r.purpose.name) : '',
          note: r.note ?? '',
          counterparty: r.counterparty ?? '',
          tags: tags[r.id] ?? const [],
        ),
    ];
    final csv = CsvExport.build(l10n.csvHeader.split('|'), entries);
    final name = range.from == null
        ? 'home_ledger_all.csv'
        : 'home_ledger_${range.from}_${range.to}.csv';
    final file = File('${dir.path}/$name');
    await file.writeAsString(csv, flush: true);
    return file;
  }
}
