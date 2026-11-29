import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/backup/data/backup_service.dart';
import 'package:home_ledger/features/backup/data/file_handoff.dart';
import 'package:home_ledger/features/backup/presentation/backup_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../helpers/fake_api.dart';
import '../../helpers/test_app.dart';

const me = ApiFixtures.profileId;

/// Temp folders instead of the share sheet and file picker.
class FakeFileHandoff implements FileHandoff {
  FakeFileHandoff(this.root);

  final Directory root;
  final shared = <(String path, String mime)>[];
  String? pick;

  @override
  Future<Directory> shareDir() async =>
      Directory('${root.path}/share')..createSync(recursive: true);

  @override
  Future<Directory> privateDir() async =>
      Directory('${root.path}/private')..createSync(recursive: true);

  @override
  Future<void> share(File file, {required String mimeType, String? subject}) async =>
      shared.add((file.path, mimeType));

  @override
  Future<String?> pickFile() async => pick;
}

Future<void> openBackup(WidgetTester tester, {bool urdu = false}) async {
  await tester.tap(find.byTooltip(urdu ? 'مزید اختیارات' : 'More options'));
  await settle(tester);
  await tester.tap(find.text(urdu ? 'ایکسپورٹ اور بیک اپ' : 'Export and backup'));
  await settle(tester);
  expect(find.byType(BackupScreen), findsOneWidget);
}

String today() => DateTime.now().toIso8601String().substring(0, 10);

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('hl_backup_flow'));
  tearDown(() => root.deleteSync(recursive: true));

  testWidgets('export this month as CSV through the share sheet', (tester) async {
    final files = FakeFileHandoff(root);
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true, files: files);
    await insertAccount(db, 'cash', owner: me);
    await insertTxn(
      db,
      type: TxnType.expense,
      account: 'cash',
      amount: 15000,
      profile: me,
      on: today(),
    );
    await openBackup(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    await tester.runAsync(() async {
      await tester.tap(find.text('Export'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settle(tester);
    expect(files.shared.single.$2, 'text/csv');
    final file = File(files.shared.single.$1);
    // UTF-8 byte-order mark first (Dart's readAsString drops it, so check the bytes).
    expect(file.readAsBytesSync().take(3), [0xEF, 0xBB, 0xBF]);
    final csv = file.readAsStringSync();
    expect(csv, startsWith('Date,Type,Amount'));
    expect(csv, contains(',Expense,150.00,PKR,Account cash,'));
  });

  testWidgets('nothing to export says so', (tester) async {
    final files = FakeFileHandoff(root);
    await pumpApp(tester, savedLocale: 'en', signedIn: true, files: files);
    await openBackup(tester);
    await tester.tap(find.text('Last month'));
    await tester.runAsync(() async {
      await tester.tap(find.text('Export'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settle(tester);
    expect(find.text('No entries in this period'), findsOneWidget);
    expect(files.shared, isEmpty);
  });

  testWidgets('back up shares a database file', (tester) async {
    final files = FakeFileHandoff(root);
    await pumpApp(tester, savedLocale: 'en', signedIn: true, files: files);
    await openBackup(tester);
    await tester.runAsync(() async {
      await tester.tap(find.text('Back up now'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await settle(tester);
    final path = files.shared.single.$1;
    expect(path, contains('home_ledger_backup_'));
    expect(BackupService.fileSchemaVersion(File(path)), isNotNull);
  });

  testWidgets('restore asks first, keeps a safety copy, reports what came back', (tester) async {
    final files = FakeFileHandoff(root);
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true, files: files);
    await insertAccount(db, 'cash', owner: me);
    await insertTxn(
      db,
      id: 't-1',
      type: TxnType.expense,
      account: 'cash',
      amount: 100,
      profile: me,
    );
    final backup = '${root.path}/mine.db';
    await tester.runAsync(() => BackupService(db).backupTo(backup));
    await db.transactionsDao.softDelete('t-1', at: DateTime.now());
    await (db.update(
      db.transactions,
    )..where((t) => t.id.equals('t-1'))).write(const TransactionsCompanion(version: Value(0)));
    files.pick = backup;

    await openBackup(tester);
    await tester.tap(find.text('Restore from a backup'));
    await settle(tester);
    expect(find.text('Restore this backup?'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Restore'));
      await Future<void>.delayed(const Duration(milliseconds: 800));
    });
    await settle(tester);
    expect(find.text('Backup restored: 1 entry added or updated.'), findsOneWidget);
    expect(File('${root.path}/private/before_restore.db').existsSync(), isTrue);
    expect((await db.transactionsDao.findById('t-1'))?.deletedAt, isNull);
  });

  testWidgets('a wrong file is refused with a clear message', (tester) async {
    final files = FakeFileHandoff(root)..pick = '${root.path}/x.txt';
    File(files.pick!).writeAsStringSync('not a backup');
    await pumpApp(tester, savedLocale: 'en', signedIn: true, files: files);
    await openBackup(tester);
    await tester.tap(find.text('Restore from a backup'));
    await settle(tester);
    await tester.runAsync(() async {
      await tester.tap(find.text('Restore'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await settle(tester);
    expect(find.text("That file isn't a Home Ledger backup."), findsOneWidget);
  });

  testWidgets('Urdu: right to left', (tester) async {
    await pumpApp(tester, savedLocale: 'ur', signedIn: true, files: FakeFileHandoff(root));
    await openBackup(tester, urdu: true);
    expect(Directionality.of(tester.element(find.byType(BackupScreen))), TextDirection.rtl);
    expect(find.text('ابھی بیک اپ بنائیں'), findsOneWidget);
  });
}
