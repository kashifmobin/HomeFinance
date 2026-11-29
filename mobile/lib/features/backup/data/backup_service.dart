import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:meta/meta.dart';

import '../../../core/db/app_database.dart';

/// Why a restore was refused.
enum RestoreError { notABackup, newerVersion, otherAccount, notSignedIn }

class RestoreException implements Exception {
  const RestoreException(this.error);
  final RestoreError error;

  @override
  String toString() => 'RestoreException($error)';
}

/// What a restore added or updated.
@immutable
class RestoreResult {
  const RestoreResult({required this.accounts, required this.entries});

  final int accounts;
  final int entries;
}

/// Local backup and restore (Phase 1, slice 16). The backup is a copy of this phone's database
/// that the person keeps (for example in Google Drive); it never goes to our server.
///
/// Restore merges, it never deletes: rows missing here are added, and a row in the backup
/// with a higher `version` replaces the one here. Synced rows are never hard-deleted
/// (CLAUDE.md), and entries made since the backup stay. Device settings (language, app lock,
/// install id) are not part of a restore.
class BackupService {
  BackupService(this._db);

  final AppDatabase _db;

  /// Synced tables in foreign-key order (parents first).
  static const tables = ['categories', 'accounts', 'transactions', 'transaction_tags', 'budgets'];

  /// Writes a consistent copy of the database to [path] (replacing it).
  Future<void> backupTo(String path) async {
    final file = File(path);
    if (file.existsSync()) file.deleteSync();
    await _db.customStatement('VACUUM INTO ?', [path]);
  }

  /// Merges the backup at [path] into this database for [profileId] (the signed-in profile).
  /// The backup is first opened on its own and upgraded to this app's schema, so older
  /// backups work; a backup from a newer app version is refused.
  Future<RestoreResult> restoreFrom(String path, {required String? profileId}) async {
    if (profileId == null) throw const RestoreException(RestoreError.notSignedIn);
    // Work on a copy so the person's file is never changed.
    final copy = File(
      '${Directory.systemTemp.path}/home_ledger_restore_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    try {
      File(path).copySync(copy.path);
      await _prepare(copy, profileId);

      await _db.customStatement('ATTACH DATABASE ? AS b', [copy.path]);
      try {
        var accounts = 0;
        var entries = 0;
        await _db.transaction(() async {
          for (final t in tables) {
            final n = await _merge(t);
            if (t == 'accounts') accounts = n;
            if (t == 'transactions') entries = n;
          }
        });
        _db.markTablesUpdated(_db.allTables);
        return RestoreResult(accounts: accounts, entries: entries);
      } finally {
        await _db.customStatement('DETACH DATABASE b');
      }
    } finally {
      if (copy.existsSync()) copy.deleteSync();
    }
  }

  /// The schema version a backup file was written with, from the SQLite header
  /// (`user_version`, 4 bytes big-endian at offset 60), without opening it. Null if the file
  /// isn't an SQLite database.
  static int? fileSchemaVersion(File file) {
    final raf = file.openSync();
    try {
      final header = raf.readSync(100);
      const magic = 'SQLite format 3\u0000';
      if (header.length < 100 || String.fromCharCodes(header.sublist(0, 16)) != magic) return null;
      return (header[60] << 24) | (header[61] << 16) | (header[62] << 8) | header[63];
    } finally {
      raf.closeSync();
    }
  }

  /// Checks the copy is ours, not newer, and only [profileId]'s; upgrades it in place.
  Future<void> _prepare(File copy, String profileId) async {
    final version = fileSchemaVersion(copy);
    if (version == null || version < 1) throw const RestoreException(RestoreError.notABackup);
    if (version > _db.schemaVersion) throw const RestoreException(RestoreError.newerVersion);

    // Opening it as AppDatabase runs our migrations up to the current schema.
    final probe = AppDatabase(NativeDatabase(copy));
    try {
      final List<QueryRow> owners;
      try {
        owners = await probe.customSelect('''
SELECT owner_profile_id AS p FROM accounts
UNION SELECT profile_id FROM transactions
UNION SELECT owner_profile_id FROM categories WHERE owner_profile_id IS NOT NULL
UNION SELECT profile_id FROM budgets''').get();
      } on Object {
        throw const RestoreException(RestoreError.notABackup);
      }
      if (owners.any((r) => r.read<String>('p') != profileId)) {
        throw const RestoreException(RestoreError.otherAccount);
      }
    } finally {
      await probe.close();
    }
  }

  /// Adds rows missing here and updates rows whose backup version is higher. Returns how many
  /// rows were added or changed.
  Future<int> _merge(String table) async {
    final cols = (await _db.customSelect('PRAGMA main.table_info($table)').get())
        .map((r) => r.read<String>('name'))
        .toList();
    final list = cols.map((c) => '"$c"').join(', ');
    final added = await _db.customUpdate(
      'INSERT INTO main.$table ($list) SELECT $list FROM b.$table '
      'WHERE id NOT IN (SELECT id FROM main.$table)',
      updateKind: UpdateKind.insert,
    );
    final sets = cols.where((c) => c != 'id').map((c) => '"$c" = src."$c"').join(', ');
    final updated = await _db.customUpdate(
      'UPDATE main.$table SET $sets FROM b.$table AS src '
      'WHERE src.id = main.$table.id AND src.version > main.$table.version',
      updateKind: UpdateKind.update,
    );
    return added + updated;
  }
}
