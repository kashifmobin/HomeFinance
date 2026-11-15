import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/profiles.dart';

import 'test_database.dart';

ProfilesCompanion serverProfile({
  String id = 'p-1',
  String name = 'Ayesha',
  String locale = 'en',
  int version = 1,
  int serverSeq = 10,
}) {
  final now = DateTime.utc(2026, 11, 15);
  return ProfilesCompanion.insert(
    id: id,
    userId: const Value('u-1'),
    kind: ProfileKind.user,
    displayName: name,
    locale: Value(locale),
    createdAt: now,
    updatedAt: now,
    version: Value(version),
    serverSeq: Value(BigInt.from(serverSeq)),
  );
}

void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  group('ProfilesDao', () {
    test('stores a profile from the server and reads it back', () async {
      await db.profilesDao.upsertFromServer(serverProfile());
      final p = await db.profilesDao.findById('p-1');
      expect(p?.displayName, 'Ayesha');
      expect(p?.kind, ProfileKind.user);
      expect(p?.currency, 'PKR');
      expect(p?.serverSeq, BigInt.from(10));
    });

    test('upsert replaces the same id instead of duplicating', () async {
      await db.profilesDao.upsertFromServer(serverProfile());
      await db.profilesDao.upsertFromServer(
        serverProfile(name: 'Ayesha K', locale: 'ur', version: 2, serverSeq: 11),
      );
      expect(await db.select(db.profiles).get(), hasLength(1));
      final p = await db.profilesDao.findById('p-1');
      expect(p?.displayName, 'Ayesha K');
      expect(p?.locale, 'ur');
      expect(p?.version, 2);
    });

    test('watchers see updates', () async {
      final names = <String?>[];
      final sub = db.profilesDao.watchById('p-1').listen((p) => names.add(p?.displayName));
      await pumpEventQueue();
      await db.profilesDao.upsertFromServer(serverProfile());
      await pumpEventQueue();
      await db.profilesDao.upsertFromServer(serverProfile(name: 'Sara'));
      await pumpEventQueue();
      expect(names, [null, 'Ayesha', 'Sara']);
      await sub.cancel();
    });

    test('soft-deleted profiles are hidden', () async {
      await db.profilesDao.upsertFromServer(serverProfile());
      await (db.update(db.profiles)..where((p) => p.id.equals('p-1'))).write(
        ProfilesCompanion(deletedAt: Value(DateTime.utc(2026, 11, 16))),
      );
      expect(await db.profilesDao.findById('p-1'), isNull);
      // The row is kept (soft delete), only hidden.
      expect(await db.select(db.profiles).get(), hasLength(1));
    });

    test('the database rejects bad values', () async {
      await expectLater(
        db.profilesDao.upsertFromServer(serverProfile(locale: 'fr')),
        throwsA(isA<Exception>()),
      );
      await expectLater(
        db.profilesDao.upsertFromServer(serverProfile(name: '')),
        throwsA(isA<Exception>()),
      );
    });
  });
}
