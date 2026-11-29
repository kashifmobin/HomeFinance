import 'package:drift/drift.dart';
import 'package:meta/meta.dart';

import '../../money/currency.dart';
import '../../money/money.dart';
import '../app_database.dart';
import '../tables/accounts.dart';
import '../tables/transactions.dart';

part 'accounts_dao.g.dart';

/// An account with its derived balance.
@immutable
class AccountBalance {
  const AccountBalance(this.account, this.balance);

  final AccountRow account;
  final Money balance;
}

/// Total balance per currency. Currencies with no accounts are absent.
Map<Currency, Money> sumBalances(Iterable<AccountBalance> balances) {
  final totals = <Currency, Money>{};
  for (final b in balances) {
    final c = b.balance.currency;
    totals[c] = (totals[c] ?? Money.zero(c)) + b.balance;
  }
  return totals;
}

/// Account queries and derived balances (DATA_MODEL.md "Derived values").
///
/// Balance = opening_balance + income − expense − transfers out + transfers in ± adjustments,
/// over transactions that are not soft-deleted. Nothing is stored; every read recomputes it in
/// SQL. A transaction's amount is in its account's currency (the write path enforces that).
/// Goal contributions join the formula with goals in Phase 2.
@DriftAccessor(tables: [Accounts, Transactions])
class AccountsDao extends DatabaseAccessor<AppDatabase> with _$AccountsDaoMixin {
  AccountsDao(super.attachedDatabase);

  // Income and adjustments (signed) add, expenses and transfers out subtract, transfers in add.
  // The CHECK constraints guarantee to_account_id is set only on transfers and differs from
  // account_id, so the first branch is exactly "transfer in".
  static const _balanceSql = '''
SELECT a.*, a.opening_balance + COALESCE((
  SELECT SUM(CASE
    WHEN t.to_account_id = a.id THEN t.amount
    WHEN t.type IN ('income', 'adjustment') THEN t.amount
    ELSE -t.amount
  END)
  FROM transactions t
  WHERE t.deleted_at IS NULL AND (t.account_id = a.id OR t.to_account_id = a.id)
), 0) AS balance
FROM accounts a
WHERE a.deleted_at IS NULL''';

  Future<void> insertAccount(AccountsCompanion row) => into(accounts).insert(row);

  /// Writes [changes] to a live account and bumps `version` (sync conflict detection).
  /// Returns false if the account is missing or deleted.
  Future<bool> updateAccount(String id, AccountsCompanion changes) => transaction(() async {
    final current = await findById(id);
    if (current == null) return false;
    await (update(
      accounts,
    )..where((a) => a.id.equals(id))).write(changes.copyWith(version: Value(current.version + 1)));
    return true;
  });

  /// Whether any live transaction uses the account (either leg of a transfer).
  Future<bool> hasTransactions(String accountId) async {
    final row = await customSelect(
      'SELECT EXISTS (SELECT 1 FROM transactions WHERE deleted_at IS NULL '
      'AND (account_id = ?1 OR to_account_id = ?1)) AS used',
      variables: [Variable.withString(accountId)],
      readsFrom: {transactions},
    ).getSingle();
    return row.read<bool>('used');
  }

  Future<AccountRow?> findById(String id) =>
      (select(accounts)..where((a) => a.id.equals(id) & a.deletedAt.isNull())).getSingleOrNull();

  /// The profile's accounts with live balances: open accounts first, then archived ones, each
  /// in the order they were created.
  Stream<List<AccountBalance>> watchBalances(String profileId) => _balances(
    '$_balanceSql AND a.owner_profile_id = ? '
    'ORDER BY a.archived_at IS NOT NULL, a.created_at, a.id',
    [Variable.withString(profileId)],
  ).watch();

  /// One account's balance, or null if it doesn't exist or is deleted.
  Future<Money?> balanceOf(String accountId) async {
    final rows = await _balances('$_balanceSql AND a.id = ?', [
      Variable.withString(accountId),
    ]).get();
    return rows.isEmpty ? null : rows.single.balance;
  }

  /// The profile's total balance per currency, over all its accounts (archived ones still hold
  /// money, so they count). Currencies with no accounts are absent.
  Stream<Map<Currency, Money>> watchTotals(String profileId) =>
      watchBalances(profileId).map(sumBalances);

  Selectable<AccountBalance> _balances(String sql, List<Variable> vars) =>
      customSelect(sql, variables: vars, readsFrom: {accounts, transactions}).map((row) {
        final account = accounts.map(row.data);
        final currency = Currency.tryFromCode(account.currency);
        if (currency == null) {
          throw StateError('Unsupported currency ${account.currency} on account ${account.id}');
        }
        return AccountBalance(account, Money.minor(row.read<int>('balance'), currency));
      });
}
