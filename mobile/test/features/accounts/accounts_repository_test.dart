import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/core/money/currency.dart';
import 'package:home_ledger/core/money/money.dart';
import 'package:home_ledger/features/accounts/data/accounts_repository.dart';
import 'package:home_ledger/features/accounts/domain/account_draft.dart';
import 'package:home_ledger/features/accounts/domain/account_kind.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../core/db/test_database.dart';

AccountInput input({
  AccountKind kind = AccountKind.cash,
  String name = 'Cash',
  int opening = 0,
  Currency currency = Currency.pkr,
  String? last4,
}) => AccountInput(
  kind: kind,
  name: name,
  opening: Money.minor(opening, currency),
  provider: kind.provider,
  last4: last4,
);

void main() {
  late AppDatabase db;
  late AccountsRepository repo;
  var now = DateTime.utc(2026, 11, 29, 10);

  setUp(() async {
    db = openTestDatabase();
    await insertProfile(db, 'p-1');
    await db.settingsDao.setCurrentProfile('p-1');
    repo = AccountsRepository(db.accountsDao, db.settingsDao, db.transactionsDao, clock: () => now);
  });
  tearDown(() => db.close());

  test('creates an account for the signed-in profile with a device UUID', () async {
    final id = await repo.create(
      input(kind: AccountKind.jazzcash, name: 'JazzCash', opening: 250000),
    );
    final row = (await db.accountsDao.findById(id))!;
    expect(
      id,
      matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')),
    );
    expect(row.ownerProfileId, 'p-1');
    expect(row.type, AccountType.wallet);
    expect(row.provider, 'JazzCash');
    expect(row.openingBalance, 250000);
    expect(row.currency, 'PKR');
    expect(row.deviceId, (await db.settingsDao.get()).installId);
    expect(row.createdAt, now);
    expect(row.version, 1);
    expect(await db.accountsDao.balanceOf(id), Money.minor(250000, Currency.pkr));
  });

  test('refuses to create while signed out', () async {
    await db.settingsDao.setCurrentProfile(null);
    await expectLater(
      repo.create(input()),
      throwsA(
        isA<AccountSaveException>().having((e) => e.error, 'error', AccountSaveError.notSignedIn),
      ),
    );
  });

  test('updates fields, bumps version and updated_at', () async {
    final id = await repo.create(input(opening: 100));
    now = now.add(const Duration(hours: 1));
    await repo.update(id, input(kind: AccountKind.bank, name: 'HBL', opening: 500, last4: '1234'));
    final row = (await db.accountsDao.findById(id))!;
    expect(row.name, 'HBL');
    expect(row.type, AccountType.bank);
    expect(row.last4, '1234');
    expect(row.openingBalance, 500);
    expect(row.version, 2);
    expect(row.updatedAt, now);
  });

  test('opening balance and currency are fixed once there are transactions', () async {
    final id = await repo.create(input(opening: 100000));
    await insertTxn(db, type: TxnType.expense, account: id, amount: 500);

    for (final changed in [
      input(opening: 200000),
      input(opening: 100000, currency: Currency.usd),
    ]) {
      await expectLater(
        repo.update(id, changed),
        throwsA(
          isA<AccountSaveException>().having(
            (e) => e.error,
            'error',
            AccountSaveError.lockedAfterTransactions,
          ),
        ),
      );
    }
    // Renaming is still fine.
    await repo.update(id, input(name: 'Pocket cash', opening: 100000));
    expect((await db.accountsDao.findById(id))!.name, 'Pocket cash');
  });

  test('a missing account cannot be updated', () async {
    await expectLater(
      repo.update('nope', input()),
      throwsA(
        isA<AccountSaveException>().having((e) => e.error, 'error', AccountSaveError.notFound),
      ),
    );
  });
}
