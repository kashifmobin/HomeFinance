import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';

import 'ledger_fixtures.dart';
import 'test_database.dart';

const food = '00000000-0000-4000-8000-000000000101';

void main() {
  late AppDatabase db;
  var n = 0;

  Future<String> add({
    TxnType type = TxnType.expense,
    String account = 'cash',
    int amount = 15000,
    String? note = 'Chai',
    String? category,
    String on = '2026-11-20',
    int minute = 0,
  }) async {
    final id = 's-${n++}';
    await insertTxn(
      db,
      id: id,
      type: type,
      account: account,
      amount: amount,
      on: on,
      category: category,
    );
    await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        note: Value(note),
        createdAt: Value(fixtureTime.add(Duration(minutes: minute))),
      ),
    );
    return id;
  }

  Future<List<(String?, int)>> suggestions({TxnType type = TxnType.expense}) async => [
    for (final s in await db.transactionsDao.repeatSuggestions(
      'p-1',
      type: type,
      since: '2026-09-01',
    ))
      (s.template.note, s.uses),
  ];

  setUp(() async {
    db = openTestDatabase();
    await insertProfile(db, 'p-1');
    await insertAccount(db, 'cash');
    await insertAccount(db, 'bank');
  });
  tearDown(() => db.close());

  test('needs at least two uses; most used first', () async {
    await add(note: 'Rickshaw', amount: 30000);
    await add(note: 'Rickshaw', amount: 30000);
    await add();
    await add();
    await add();
    await add(note: 'Once');
    expect(await suggestions(), [('Chai', 3), ('Rickshaw', 2)]);
  });

  test('groups notes ignoring case and spaces; the template is the latest entry', () async {
    await add(note: 'chai', minute: 1);
    await add(note: ' Chai ', minute: 5);
    final s = await db.transactionsDao.repeatSuggestions(
      'p-1',
      type: TxnType.expense,
      since: '2026-09-01',
    );
    expect(s.single.uses, 2);
    expect(s.single.template.note, ' Chai ');
  });

  test('different amount, account or category is a different suggestion', () async {
    await add();
    await add(amount: 20000);
    await add(account: 'bank');
    await add(category: food);
    expect(await suggestions(), isEmpty);
  });

  test('type, window, deleted rows and archived accounts/categories', () async {
    await add(type: TxnType.income, note: 'Pocket money');
    await add(type: TxnType.income, note: 'Pocket money');
    expect(await suggestions(), isEmpty);
    expect(await suggestions(type: TxnType.income), [('Pocket money', 2)]);

    await add(on: '2026-08-01');
    await add(on: '2026-08-02');
    expect(await suggestions(), isEmpty, reason: 'older than the window');

    final a = await add();
    await add();
    expect(await suggestions(), [('Chai', 2)]);
    await db.transactionsDao.softDelete(a, at: fixtureTime);
    expect(await suggestions(), isEmpty);

    await add(account: 'bank', note: 'Fuel');
    await add(account: 'bank', note: 'Fuel');
    await (db.update(
      db.accounts,
    )..where((x) => x.id.equals('bank'))).write(AccountsCompanion(archivedAt: Value(fixtureTime)));
    expect(await suggestions(), isEmpty);

    await add(category: food, note: 'Milk');
    await add(category: food, note: 'Milk');
    expect(await suggestions(), [('Milk', 2)]);
    await (db.update(
      db.categories,
    )..where((c) => c.id.equals(food))).write(CategoriesCompanion(archivedAt: Value(fixtureTime)));
    expect(await suggestions(), isEmpty);
  });

  test('at most six', () async {
    for (var i = 0; i < 8; i++) {
      await add(note: 'Item $i');
      await add(note: 'Item $i');
    }
    expect(await suggestions(), hasLength(6));
  });
}
