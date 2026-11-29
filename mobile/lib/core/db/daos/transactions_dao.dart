import 'package:drift/drift.dart';
import 'package:meta/meta.dart';

import '../../money/currency.dart';
import '../../money/money.dart';
import '../app_database.dart';
import '../tables/transactions.dart';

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
@DriftAccessor(tables: [Transactions])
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
  }) async {
    final row = await customSelect(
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
    ).getSingle();
    return PeriodTotals(
      income: Money.minor(row.read<int>('income'), currency),
      expense: Money.minor(row.read<int>('expense'), currency),
    );
  }
}
