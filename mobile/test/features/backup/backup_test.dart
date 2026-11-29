import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/backup/data/backup_service.dart';
import 'package:home_ledger/features/backup/domain/csv_export.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../core/db/test_database.dart';

void main() {
  group('CsvExport', () {
    const header = [
      'Date',
      'Type',
      'Amount',
      'Currency',
      'Account',
      'To account',
      'Category',
      'Method',
      'Purpose',
      'Note',
      'Who or where',
      'Tags',
    ];

    test('BOM, header, CRLF rows and quoting', () {
      final csv = CsvExport.build(header, const [
        CsvEntry(
          date: '2026-11-29',
          type: 'Expense',
          amount: '150.00',
          currency: 'PKR',
          account: 'Cash',
          category: 'Eating out',
          note: 'chai, "special"',
          tags: ['eid', 'family'],
        ),
      ]);
      expect(csv.startsWith('﻿Date,Type,Amount,'), isTrue);
      final lines = csv.substring(1).split('\r\n');
      expect(
        lines[1],
        '2026-11-29,Expense,150.00,PKR,Cash,,Eating out,,,"chai, ""special""",,"eid, family"',
      );
      expect(lines.last, '');
    });

    test('text that a spreadsheet would run as a formula is neutralised; amounts are not', () {
      final csv = CsvExport.build(header, const [
        CsvEntry(
          date: '2026-11-29',
          type: 'Adjustment',
          amount: '-25.50',
          currency: 'PKR',
          account: '=HYPERLINK("x")',
          note: '+92300',
          counterparty: '@me',
        ),
      ]);
      final row = csv.split('\r\n')[1];
      expect(row, startsWith('2026-11-29,Adjustment,-25.50,PKR,"\'=HYPERLINK(""x"")",'));
      expect(row, contains("'+92300"));
      expect(row, contains("'@me"));
    });

    test('Urdu text is written as it is', () {
      final csv = CsvExport.build(header, const [
        CsvEntry(date: '2026-11-29', type: 'خرچ', amount: '1.00', currency: 'PKR', account: 'نقد'),
      ]);
      expect(csv, contains('2026-11-29,خرچ,1.00,PKR,نقد'));
    });
  });

  group('BackupService', () {
    late Directory dir;
    late AppDatabase db;

    setUp(() async {
      dir = Directory.systemTemp.createTempSync('hl_backup_test');
      db = openTestDatabase();
      await insertProfile(db, 'p-1');
      await insertAccount(db, 'cash', opening: 100000);
      await insertTxn(db, id: 't-1', type: TxnType.expense, account: 'cash', amount: 15000);
      await db.transactionsDao.replaceTags(
        't-1',
        profileId: 'p-1',
        tags: ['eid'],
        at: fixtureTime,
        newId: () => 'tag-1',
      );
    });
    tearDown(() async {
      await db.close();
      dir.deleteSync(recursive: true);
    });

    Future<AppDatabase> freshPhone() async {
      final other = openTestDatabase();
      await insertProfile(other, 'p-1');
      return other;
    }

    test('backup then restore on an empty phone brings everything back', () async {
      final path = '${dir.path}/backup.db';
      await BackupService(db).backupTo(path);
      expect(BackupService.fileSchemaVersion(File(path)), db.schemaVersion);

      final phone = await freshPhone();
      addTearDown(phone.close);
      final r = await BackupService(phone).restoreFrom(path, profileId: 'p-1');
      expect((r.accounts, r.entries), (1, 1));
      expect((await phone.accountsDao.balanceOf('cash'))!.minor, 85000);
      expect(await phone.transactionsDao.tagsOf('t-1'), ['eid']);
    });

    test('restore merges: newer rows win, nothing is deleted, later entries stay', () async {
      final path = '${dir.path}/backup.db';
      await BackupService(db).backupTo(path);

      final phone = await freshPhone();
      addTearDown(phone.close);
      // This phone already has t-1 at a lower version, and a newer entry of its own.
      await insertAccount(phone, 'cash', opening: 100000);
      await insertTxn(phone, id: 't-1', type: TxnType.expense, account: 'cash', amount: 99);
      await insertTxn(phone, id: 'mine', type: TxnType.expense, account: 'cash', amount: 500);
      await (db.update(db.transactions)..where((t) => t.id.equals('t-1'))).write(
        const TransactionsCompanion(version: Value(5), amount: Value(15000)),
      );
      await BackupService(db).backupTo(path);

      await BackupService(phone).restoreFrom(path, profileId: 'p-1');
      final t1 = await phone.transactionsDao.findById('t-1');
      expect((t1!.amount, t1.version), (15000, 5));
      expect(await phone.transactionsDao.findById('mine'), isNotNull);
    });

    test("another account's backup is refused and nothing changes", () async {
      final path = '${dir.path}/backup.db';
      await BackupService(db).backupTo(path);
      final phone = openTestDatabase();
      addTearDown(phone.close);
      await insertProfile(phone, 'p-2');
      await expectLater(
        BackupService(phone).restoreFrom(path, profileId: 'p-2'),
        throwsA(isA<RestoreException>().having((e) => e.error, 'error', RestoreError.otherAccount)),
      );
      expect(await phone.select(phone.transactions).get(), isEmpty);
    });

    test('a file that is not a backup is refused', () async {
      final path = '${dir.path}/notes.txt';
      File(path).writeAsStringSync('hello');
      await expectLater(
        BackupService(db).restoreFrom(path, profileId: 'p-1'),
        throwsA(isA<RestoreException>().having((e) => e.error, 'error', RestoreError.notABackup)),
      );
    });

    test('a backup from a newer app version is refused', () async {
      final path = '${dir.path}/newer.db';
      await BackupService(db).backupTo(path);
      final raw = NativeDatabase(File(path));
      final newer = AppDatabase(raw);
      await newer.customSelect('SELECT 1').get();
      await newer.customStatement('PRAGMA user_version = ${db.schemaVersion + 1}');
      await newer.close();
      await expectLater(
        BackupService(db).restoreFrom(path, profileId: 'p-1'),
        throwsA(isA<RestoreException>().having((e) => e.error, 'error', RestoreError.newerVersion)),
      );
    });

    test('signed out: refused', () async {
      await expectLater(
        BackupService(db).restoreFrom('x', profileId: null),
        throwsA(isA<RestoreException>().having((e) => e.error, 'error', RestoreError.notSignedIn)),
      );
    });
  });
}
