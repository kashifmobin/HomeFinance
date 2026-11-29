import 'package:drift/drift.dart';
import 'package:meta/meta.dart';

import '../../money/currency.dart';
import '../../money/money.dart';
import '../app_database.dart';
import '../tables/ledger_enums.dart';
import '../tables/transaction_tags.dart';
import '../tables/transactions.dart';
import 'transaction_query.dart';

part 'transactions_dao.g.dart';

/// Income and expense for a period. Transfers and adjustments are in neither (CLAUDE.md).
@immutable
class PeriodTotals {
  const PeriodTotals({required this.income, required this.expense});

  final Money income;
  final Money expense;
}

/// Transaction queries. Soft-deleted rows (`deleted_at` set) are never returned to the UI and
/// never count towards balances or totals.
@DriftAccessor(tables: [Transactions, TransactionTags])
class TransactionsDao extends DatabaseAccessor<AppDatabase> with _$TransactionsDaoMixin {
  TransactionsDao(super.attachedDatabase);

  Future<void> insertTransaction(TransactionsCompanion row) => into(transactions).insert(row);

  Future<TransactionRow?> findById(String id) => (select(
    transactions,
  )..where((t) => t.id.equals(id) & t.deletedAt.isNull())).getSingleOrNull();

  /// The profile's latest transactions, newest first.
  Stream<List<TransactionRow>> watchRecent(String profileId, {int limit = 50}) =>
      (select(transactions)
            ..where((t) => t.profileId.equals(profileId) & t.deletedAt.isNull())
            ..orderBy([
              (t) => OrderingTerm.desc(t.occurredOn),
              (t) => OrderingTerm.desc(t.occurredAt),
              (t) => OrderingTerm.desc(t.id),
            ])
            ..limit(limit))
          .watch();

  /// Writes [changes] to a live transaction and bumps `version`. False if missing or deleted.
  Future<bool> updateTransaction(String id, TransactionsCompanion changes) => transaction(() async {
    final current = await findById(id);
    if (current == null) return false;
    await (update(
      transactions,
    )..where((t) => t.id.equals(id))).write(changes.copyWith(version: Value(current.version + 1)));
    return true;
  });

  /// The transaction's live tags, alphabetically.
  Future<List<String>> tagsOf(String transactionId) async {
    final rows =
        await (select(transactionTags)
              ..where((t) => t.transactionId.equals(transactionId) & t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.tag)]))
            .get();
    return [for (final r in rows) r.tag];
  }

  /// Makes the live tags exactly [tags] (already normalised): removed ones are soft-deleted,
  /// new ones inserted with ids from [newId]. Unchanged tags are left alone.
  Future<void> replaceTags(
    String transactionId, {
    required String profileId,
    required List<String> tags,
    required DateTime at,
    required String Function() newId,
    String? deviceId,
  }) => transaction(() async {
    final live = await (select(
      transactionTags,
    )..where((t) => t.transactionId.equals(transactionId) & t.deletedAt.isNull())).get();
    final keep = tags.toSet();
    final utc = at.toUtc();
    for (final row in live.where((r) => !keep.contains(r.tag))) {
      await (update(transactionTags)..where((t) => t.id.equals(row.id))).write(
        TransactionTagsCompanion(
          deletedAt: Value(utc),
          updatedAt: Value(utc),
          version: Value(row.version + 1),
          deviceId: Value(deviceId),
        ),
      );
    }
    final existing = {for (final r in live) r.tag};
    for (final tag in tags.where((t) => !existing.contains(t))) {
      await into(transactionTags).insert(
        TransactionTagsCompanion.insert(
          id: newId(),
          transactionId: transactionId,
          profileId: profileId,
          tag: tag,
          createdAt: utc,
          updatedAt: utc,
          deviceId: Value(deviceId),
        ),
      );
    }
  });

  /// Entries matching [query], newest first (TXN-09). Filtered in SQL on the profile's live
  /// rows; the `(profile_id, occurred_on)` index bounds the scan to one profile.
  Stream<List<TransactionRow>> watchSearch(
    String profileId,
    TransactionQuery query, {
    int limit = 200,
  }) => _search(profileId, query, limit).watch();

  Future<List<TransactionRow>> search(
    String profileId,
    TransactionQuery query, {
    int limit = 200,
  }) => _search(profileId, query, limit).get();

  SimpleSelectStatement<$TransactionsTable, TransactionRow> _search(
    String profileId,
    TransactionQuery q,
    int limit,
  ) {
    final stmt = select(transactions)
      ..where((t) {
        var e = t.profileId.equals(profileId) & t.deletedAt.isNull();
        if (q.from != null) e &= t.occurredOn.isBiggerOrEqualValue(q.from!);
        if (q.to != null) e &= t.occurredOn.isSmallerOrEqualValue(q.to!);
        if (q.types.isNotEmpty) e &= t.type.isInValues(q.types);
        if (q.accountIds.isNotEmpty) {
          e &= t.accountId.isIn(q.accountIds) | t.toAccountId.isIn(q.accountIds);
        }
        if (q.categoryIds.isNotEmpty || q.uncategorized) {
          Expression<bool>? c;
          if (q.categoryIds.isNotEmpty) c = t.categoryId.isIn(q.categoryIds);
          if (q.uncategorized) c = c == null ? t.categoryId.isNull() : (c | t.categoryId.isNull());
          e &= c!;
        }
        if (q.methods.isNotEmpty) e &= t.method.isInValues(q.methods);
        if (q.minAmount != null) e &= t.amount.abs().isBiggerOrEqualValue(q.minAmount!);
        if (q.maxAmount != null) e &= t.amount.abs().isSmallerOrEqualValue(q.maxAmount!);
        if (q.tag != null) e &= existsQuery(_liveTag(t, (tag) => tag.tag.equals(q.tag!)));
        final text = q.text.trim().toLowerCase();
        if (text.isNotEmpty) {
          final pattern = '%${_escapeLike(text)}%';
          var m =
              t.note.lower().like(pattern, escapeChar: r'\') |
              t.counterparty.lower().like(pattern, escapeChar: r'\') |
              t.methodLabel.lower().like(pattern, escapeChar: r'\') |
              existsQuery(_liveTag(t, (tag) => tag.tag.like(pattern, escapeChar: r'\')));
          if (q.textCategoryIds.isNotEmpty) m |= t.categoryId.isIn(q.textCategoryIds);
          e &= m;
        }
        return e;
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredOn),
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.id),
      ])
      ..limit(limit);
    return stmt;
  }

  SimpleSelectStatement<$TransactionTagsTable, TransactionTagRow> _liveTag(
    $TransactionsTable t,
    Expression<bool> Function($TransactionTagsTable tag) match,
  ) =>
      select(transactionTags)
        ..where((tag) => tag.transactionId.equalsExp(t.id) & tag.deletedAt.isNull() & match(tag));

  static String _escapeLike(String s) =>
      s.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');

  /// The profile's most recently entered live transaction of [type] (by `created_at`), for
  /// quick-add defaults.
  Future<TransactionRow?> lastEntered(String profileId, TxnType type) =>
      (select(transactions)
            ..where(
              (t) =>
                  t.profileId.equals(profileId) & t.deletedAt.isNull() & t.type.equalsValue(type),
            )
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt), (t) => OrderingTerm.desc(t.id)])
            ..limit(1))
          .getSingleOrNull();

  /// Repeat entries suggested from history (FAST-02): entries of [type] with the same
  /// account, category, amount and note (ignoring case and outer spaces) entered at least
  /// [minUses] times on or after [since] (`YYYY-MM-DD`). Most used first, then most recent.
  /// Each result is the latest entry of its group plus how often it was used. Groups whose
  /// account or category is archived or deleted are left out.
  Future<List<({TransactionRow template, int uses})>> repeatSuggestions(
    String profileId, {
    required TxnType type,
    required String since,
    int minUses = 2,
    int limit = 6,
  }) async {
    // SQLite returns the bare t.* columns from the row that has MAX(created_at).
    final rows = await customSelect(
      """
SELECT t.*, MAX(t.created_at) AS last_created, COUNT(*) AS uses
FROM transactions t
JOIN accounts a ON a.id = t.account_id AND a.deleted_at IS NULL AND a.archived_at IS NULL
WHERE t.profile_id = ?1 AND t.deleted_at IS NULL AND t.type = ?5
  AND t.occurred_on >= ?2
  AND (t.category_id IS NULL OR EXISTS (
    SELECT 1 FROM categories c
    WHERE c.id = t.category_id AND c.deleted_at IS NULL AND c.archived_at IS NULL))
GROUP BY t.type, t.account_id, COALESCE(t.category_id, ''), t.amount,
  COALESCE(lower(trim(t.note)), '')
HAVING COUNT(*) >= ?3
ORDER BY uses DESC, last_created DESC
LIMIT ?4""",
      variables: [
        Variable.withString(profileId),
        Variable.withString(since),
        Variable.withInt(minUses),
        Variable.withInt(limit),
        Variable.withString(type.name),
      ],
      readsFrom: {transactions, attachedDatabase.accounts, attachedDatabase.categories},
    ).get();
    return [for (final r in rows) (template: transactions.map(r.data), uses: r.read<int>('uses'))];
  }

  /// The profile's own payment method names (`other` + `method_label`), most recently used
  /// first, for the method picker.
  Future<List<String>> usedMethodLabels(String profileId, {int limit = 8}) async {
    final rows = await customSelect(
      'SELECT method_label, MAX(created_at) AS last FROM transactions '
      "WHERE profile_id = ?1 AND deleted_at IS NULL AND method = 'other' "
      'AND method_label IS NOT NULL GROUP BY lower(method_label) ORDER BY last DESC LIMIT ?2',
      variables: [Variable.withString(profileId), Variable.withInt(limit)],
      readsFrom: {transactions},
    ).get();
    return [for (final r in rows) r.read<String>('method_label')];
  }

  /// The profile's live entries of [type] on [day] (`YYYY-MM-DD`), in the order they were
  /// entered ("same as yesterday", FAST-12).
  Future<List<TransactionRow>> entriesOn(String profileId, String day, TxnType type) =>
      (select(transactions)
            ..where(
              (t) =>
                  t.profileId.equals(profileId) &
                  t.deletedAt.isNull() &
                  t.occurredOn.equals(day) &
                  t.type.equalsValue(type),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(t.id)]))
          .get();

  /// Soft-deletes a transaction (TXN-06). Returns false if it was missing or already deleted.
  Future<bool> softDelete(String id, {required DateTime at}) async {
    final n = await customUpdate(
      'UPDATE transactions SET deleted_at = ?1, updated_at = ?1, version = version + 1 '
      'WHERE id = ?2 AND deleted_at IS NULL',
      variables: [Variable.withDateTime(at.toUtc()), Variable.withString(id)],
      updates: {transactions},
      updateKind: UpdateKind.update,
    );
    return n == 1;
  }

  /// Undoes [softDelete]. Returns false if the transaction wasn't deleted.
  Future<bool> restore(String id, {required DateTime at}) async {
    final n = await customUpdate(
      'UPDATE transactions SET deleted_at = NULL, updated_at = ?1, version = version + 1 '
      'WHERE id = ?2 AND deleted_at IS NOT NULL',
      variables: [Variable.withDateTime(at.toUtc()), Variable.withString(id)],
      updates: {transactions},
      updateKind: UpdateKind.update,
    );
    return n == 1;
  }

  /// Income and expense in [currency] for `occurred_on` in [from]..[to] (inclusive,
  /// `YYYY-MM-DD`). Transfers and adjustments are left out.
  Future<PeriodTotals> periodTotals(
    String profileId, {
    required String from,
    required String to,
    Currency currency = Currency.pkr,
  }) => _periodTotals(profileId, from, to, currency).getSingle();

  /// [periodTotals], updated on every change.
  Stream<PeriodTotals> watchPeriodTotals(
    String profileId, {
    required String from,
    required String to,
    Currency currency = Currency.pkr,
  }) => _periodTotals(profileId, from, to, currency).watchSingle();

  Selectable<PeriodTotals> _periodTotals(
    String profileId,
    String from,
    String to,
    Currency currency,
  ) =>
      customSelect(
        "SELECT COALESCE(SUM(CASE WHEN type = 'income' THEN amount END), 0) AS income, "
        "COALESCE(SUM(CASE WHEN type = 'expense' THEN amount END), 0) AS expense "
        'FROM transactions WHERE deleted_at IS NULL AND profile_id = ? AND currency = ? '
        'AND occurred_on BETWEEN ? AND ?',
        variables: [
          Variable.withString(profileId),
          Variable.withString(currency.code),
          Variable.withString(from),
          Variable.withString(to),
        ],
        readsFrom: {transactions},
      ).map(
        (row) => PeriodTotals(
          income: Money.minor(row.read<int>('income'), currency),
          expense: Money.minor(row.read<int>('expense'), currency),
        ),
      );
}
