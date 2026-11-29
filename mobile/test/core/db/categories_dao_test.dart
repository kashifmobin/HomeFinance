import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/seed/system_categories.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';

import 'ledger_fixtures.dart';
import 'test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = openTestDatabase();
    await insertProfile(db, 'p-1');
    await insertProfile(db, 'p-2');
  });
  tearDown(() => db.close());

  CategoriesCompanion own(String id, String owner, {CategoryKind kind = CategoryKind.expense}) =>
      CategoriesCompanion.insert(
        id: id,
        ownerProfileId: Value(owner),
        name: 'Mine $id',
        kind: kind,
        createdAt: fixtureTime,
        updatedAt: fixtureTime,
      );

  test('the seed matches shared/system_categories.json (same ids as the server)', () {
    final json = jsonDecode(
      File('../shared/system_categories.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final shared = (json['categories']! as List<Object?>).cast<Map<String, Object?>>();
    expect(
      [
        for (final c in systemCategories) [c.id, c.key, c.kind.name, c.purpose.name, c.name],
      ],
      [
        for (final c in shared) [c['id'], c['key'], c['kind'], c['purpose'], c['name']],
      ],
    );
  });

  test('a new database has the default categories', () async {
    final rows = await db.select(db.categories).get();
    expect(rows, hasLength(systemCategories.length));
    expect((await db.categoriesDao.findBySystemKey('charity'))?.purpose, PurposeType.give);
    expect((await db.categoriesDao.findBySystemKey('savings'))?.purpose, PurposeType.save);
  });

  test('re-seeding adds nothing and keeps edits', () async {
    await (db.update(db.categories)..where((c) => c.systemKey.equals('rent'))).write(
      const CategoriesCompanion(name: Value('House rent')),
    );
    await db.categoriesDao.insertSystemDefaults(fixtureTime);
    expect(await db.select(db.categories).get(), hasLength(systemCategories.length));
    expect((await db.categoriesDao.findBySystemKey('rent'))?.name, 'House rent');
  });

  test(
    'pickable: defaults of that kind in seed order, then my own; not others\' or archived',
    () async {
      await db.categoriesDao.insertCategory(own('mine', 'p-1'));
      await db.categoriesDao.insertCategory(own('mine-income', 'p-1', kind: CategoryKind.income));
      await db.categoriesDao.insertCategory(own('theirs', 'p-2'));
      await (db.update(db.categories)..where((c) => c.systemKey.equals('rent'))).write(
        CategoriesCompanion(archivedAt: Value(fixtureTime)),
      );

      final expense = await db.categoriesDao.watchPickable('p-1', CategoryKind.expense).first;
      expect(expense.map((c) => c.systemKey ?? c.id), [
        for (final c in systemCategories)
          if (c.kind == CategoryKind.expense && c.key != 'rent') c.key,
        'mine',
      ]);

      final income = await db.categoriesDao.watchPickable('p-1', CategoryKind.income).first;
      expect(income.last.id, 'mine-income');
      expect(income.where((c) => c.kind != CategoryKind.income), isEmpty);
    },
  );

  test('system rows have a key and no owner; user rows the reverse', () async {
    Future<void> rejects(CategoriesCompanion row) =>
        expectLater(db.categoriesDao.insertCategory(row), throwsA(isA<Exception>()));

    await rejects(own('x', 'p-1').copyWith(systemKey: const Value('food_groceries_2')));
    await rejects(own('y', 'p-1').copyWith(isSystem: const Value(true)));
    await rejects(own('z', 'p-1').copyWith(ownerProfileId: const Value(null)));
    // Keys are unique.
    await rejects(
      own('k', 'p-1').copyWith(
        ownerProfileId: const Value(null),
        isSystem: const Value(true),
        systemKey: const Value('rent'),
      ),
    );
  });
}
