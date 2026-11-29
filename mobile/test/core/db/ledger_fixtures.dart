import 'package:drift/drift.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/core/db/tables/profiles.dart';

/// Small builders for ledger rows in DAO tests. Amounts are minor units (paisa).
final fixtureTime = DateTime.utc(2026, 11, 20, 9);

Future<void> insertProfile(AppDatabase db, String id) => db
    .into(db.profiles)
    .insert(
      ProfilesCompanion.insert(
        id: id,
        kind: ProfileKind.user,
        displayName: 'Profile $id',
        createdAt: fixtureTime,
        updatedAt: fixtureTime,
      ),
    );

Future<void> insertAccount(
  AppDatabase db,
  String id, {
  String owner = 'p-1',
  int opening = 0,
  AccountType type = AccountType.cash,
  String currency = 'PKR',
  String? last4,
  DateTime? archivedAt,
  DateTime? createdAt,
}) => db.accountsDao.insertAccount(
  AccountsCompanion.insert(
    id: id,
    ownerProfileId: owner,
    name: 'Account $id',
    type: type,
    currency: Value(currency),
    openingBalance: Value(opening),
    last4: Value(last4),
    archivedAt: Value(archivedAt),
    createdAt: createdAt ?? fixtureTime,
    updatedAt: fixtureTime,
  ),
);

var _txnCounter = 0;

/// Inserts a transaction and returns its id.
Future<String> insertTxn(
  AppDatabase db, {
  required TxnType type,
  required String account,
  required int amount,
  String? to,
  String profile = 'p-1',
  String on = '2026-11-20',
  String currency = 'PKR',
  String? category,
  String? id,
}) async {
  final txnId = id ?? 't-${++_txnCounter}';
  await db.transactionsDao.insertTransaction(
    TransactionsCompanion.insert(
      id: txnId,
      profileId: profile,
      type: type,
      accountId: account,
      toAccountId: Value(to),
      amount: amount,
      currency: Value(currency),
      occurredOn: on,
      occurredAt: DateTime.parse('${on}T09:00:00Z'),
      categoryId: Value(category),
      createdAt: fixtureTime,
      updatedAt: fixtureTime,
    ),
  );
  return txnId;
}
