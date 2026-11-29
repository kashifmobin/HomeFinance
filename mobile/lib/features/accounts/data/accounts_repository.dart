import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/daos/accounts_dao.dart';
import '../../../core/db/daos/settings_dao.dart';
import '../../../core/db/db_providers.dart';
import '../domain/account_draft.dart';

/// Why a save was refused (beyond form validation).
enum AccountSaveError { notSignedIn, notFound, lockedAfterTransactions }

class AccountSaveException implements Exception {
  const AccountSaveException(this.error);
  final AccountSaveError error;

  @override
  String toString() => 'AccountSaveException($error)';
}

/// Creates and edits accounts in the local database (offline; sync arrives in Phase 3).
///
/// Ids are UUIDs made on the device. Once an account has transactions its opening balance and
/// currency are fixed: changing them would rewrite history, so corrections go through a
/// reconciliation adjustment instead (ACC-03).
class AccountsRepository {
  AccountsRepository(this._accounts, this._settings, {DateTime Function()? clock, Uuid? uuid})
    : _clock = clock ?? DateTime.now,
      _uuid = uuid ?? const Uuid();

  final AccountsDao _accounts;
  final SettingsDao _settings;
  final DateTime Function() _clock;
  final Uuid _uuid;

  /// Saves a new account for the signed-in profile and returns its id.
  Future<String> create(AccountInput input) async {
    final settings = await _settings.get();
    final profileId = settings.currentProfileId;
    if (profileId == null) throw const AccountSaveException(AccountSaveError.notSignedIn);
    final now = _clock().toUtc();
    final id = _uuid.v4();
    await _accounts.insertAccount(
      AccountsCompanion.insert(
        id: id,
        ownerProfileId: profileId,
        name: input.name,
        type: input.kind.type,
        provider: Value(input.provider),
        last4: Value(input.last4),
        currency: Value(input.opening.currency.code),
        openingBalance: Value(input.opening.minor),
        createdAt: now,
        updatedAt: now,
        deviceId: Value(settings.installId),
      ),
    );
    return id;
  }

  /// Updates an account. Throws [AccountSaveException] if it is gone, or if the opening
  /// balance or currency would change on an account that already has transactions.
  Future<void> update(String id, AccountInput input) async {
    final current = await _accounts.findById(id);
    if (current == null) throw const AccountSaveException(AccountSaveError.notFound);
    final moneyChanged =
        current.openingBalance != input.opening.minor ||
        current.currency != input.opening.currency.code;
    if (moneyChanged && await _accounts.hasTransactions(id)) {
      throw const AccountSaveException(AccountSaveError.lockedAfterTransactions);
    }
    final ok = await _accounts.updateAccount(
      id,
      AccountsCompanion(
        name: Value(input.name),
        type: Value(input.kind.type),
        provider: Value(input.provider),
        last4: Value(input.last4),
        currency: Value(input.opening.currency.code),
        openingBalance: Value(input.opening.minor),
        updatedAt: Value(_clock().toUtc()),
        deviceId: Value((await _settings.get()).installId),
      ),
    );
    if (!ok) throw const AccountSaveException(AccountSaveError.notFound);
  }

  Future<bool> hasTransactions(String id) => _accounts.hasTransactions(id);
}

final accountsRepositoryProvider = Provider<AccountsRepository>(
  (ref) => AccountsRepository(ref.watch(accountsDaoProvider), ref.watch(settingsDaoProvider)),
);
