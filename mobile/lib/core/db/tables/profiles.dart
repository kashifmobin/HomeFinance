import 'package:drift/drift.dart';

/// A person in the ledger (DATA_MODEL.md `profiles`): the user's own profile, or a managed child
/// profile with no login. Synced; mirrors the server table, plus a nullable `server_seq` that is
/// set when the row comes from the server.
enum ProfileKind { user, managed }

@DataClassName('ProfileRow')
class Profiles extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get userId => text().nullable()();
  TextColumn get kind => textEnum<ProfileKind>()();
  TextColumn get displayName => text().withLength(min: 1, max: 60)();
  TextColumn get avatar => text().nullable()();

  /// Calendar date `YYYY-MM-DD` (no time zone), like the API.
  TextColumn get birthDate => text().nullable()();
  TextColumn get currency => text().withLength(min: 3, max: 3).withDefault(const Constant('PKR'))();
  TextColumn get locale => text().withDefault(const Constant('en'))();
  TextColumn get managedBy => text().nullable()();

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
  List<String> get customConstraints => ["CHECK (locale IN ('en', 'ur'))"];
}
