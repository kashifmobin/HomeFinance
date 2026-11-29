import 'package:drift/drift.dart';

import 'ledger_enums.dart';
import 'profiles.dart';

/// A place where money sits (DATA_MODEL.md `accounts`). Synced.
///
/// The balance is never stored: it is derived from `opening_balance` and the account's
/// transactions (`AccountsDao.watchBalances`).
@DataClassName('AccountRow')
@TableIndex(name: 'accounts_owner_profile_id_idx', columns: {#ownerProfileId})
class Accounts extends Table {
  TextColumn get id => text()(); // UUID generated on the device
  @ReferenceName('ownedAccounts')
  TextColumn get ownerProfileId => text().references(Profiles, #id)();

  /// Shared family account; FK added when `families` arrives (Phase 3).
  TextColumn get familyId => text().nullable()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get type => textEnum<AccountType>()();

  /// 'HBL', 'JazzCash', 'Easypaisa', ...
  TextColumn get provider => text().nullable()();

  /// Label only: the last 4 digits, never a full number (CLAUDE.md).
  TextColumn get last4 => text().nullable()();
  TextColumn get currency => text().withLength(min: 3, max: 3).withDefault(const Constant('PKR'))();

  /// Minor units (paisa). May be negative, e.g. a card that starts in debt.
  IntColumn get openingBalance => integer().withDefault(const Constant(0))();

  /// A parent holding a child's money (Phase 3).
  @ReferenceName('heldAccounts')
  TextColumn get heldBy => text().nullable().references(Profiles, #id)();
  DateTimeColumn get archivedAt => dateTime().nullable()();

  /// When the person last checked this balance against reality (ACC-03), whether or not it
  /// needed an adjustment. Drives the "Still right?" reminder (FAST-12). v5.
  DateTimeColumn get reconciledAt => dateTime().nullable()();

  // Sync columns (DATA_MODEL.md).
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get deviceId => text().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  Int64Column get serverSeq => int64().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (last4 IS NULL OR (length(last4) = 4 AND last4 GLOB '[0-9][0-9][0-9][0-9]'))",
    'CHECK (opening_balance BETWEEN -1000000000000000 AND 1000000000000000)',
  ];
}
