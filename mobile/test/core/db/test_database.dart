import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:home_ledger/core/db/app_database.dart';

/// A fresh in-memory database for each test (CLAUDE.md: DAO tests on in-memory SQLite).
AppDatabase openTestDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}
