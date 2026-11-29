import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/profiles.dart';

part 'profiles_dao.g.dart';

/// Profile queries. Soft-deleted rows (`deleted_at` set) are never returned to the UI.
@DriftAccessor(tables: [Profiles])
class ProfilesDao extends DatabaseAccessor<AppDatabase> with _$ProfilesDaoMixin {
  ProfilesDao(super.attachedDatabase);

  SimpleSelectStatement<$ProfilesTable, ProfileRow> _live(String id) =>
      select(profiles)..where((p) => p.id.equals(id) & p.deletedAt.isNull());

  Stream<ProfileRow?> watchById(String id) => _live(id).watchSingleOrNull();

  Future<ProfileRow?> findById(String id) => _live(id).getSingleOrNull();

  /// Stores a profile received from the API (sign-in, `/v1/me`). Inserts or replaces by id.
  /// Conflict rules for edits made offline arrive with sync in Phase 3.
  Future<void> upsertFromServer(ProfilesCompanion row) =>
      into(profiles).insertOnConflictUpdate(row);
}
