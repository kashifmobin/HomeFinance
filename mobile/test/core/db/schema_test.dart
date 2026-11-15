import 'dart:convert';
import 'dart:io';

import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_database.dart';

/// Migration safety net. From schema v2 on, `dart run drift_dev make-migrations` also generates
/// step-by-step upgrade tests under test/drift/; these checks make sure that step isn't skipped.
void main() {
  test('the created database matches the schema declared in code', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    await db.validateDatabaseSchema();
  });

  test('every schema version has a committed snapshot', () {
    final db = openTestDatabase();
    addTearDown(db.close);
    for (var v = 1; v <= db.schemaVersion; v++) {
      final file = File('drift_schemas/app_database/drift_schema_v$v.json');
      expect(
        file.existsSync(),
        isTrue,
        reason: 'Missing snapshot for v$v. Run: dart run drift_dev make-migrations',
      );
    }
  });

  test('the latest snapshot lists the tables in code', () {
    final db = openTestDatabase();
    addTearDown(db.close);
    final json = jsonDecode(
      File('drift_schemas/app_database/drift_schema_v${db.schemaVersion}.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final entities = (json['entities']! as List<Object?>).cast<Map<String, Object?>>();
    final names = {
      for (final e in entities) (e['data']! as Map<String, Object?>)['name']! as String,
    };
    expect(names, containsAll(db.allTables.map((t) => t.actualTableName)));
  });
}
