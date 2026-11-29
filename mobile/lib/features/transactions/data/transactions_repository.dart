import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/daos/accounts_dao.dart';
import '../../../core/db/daos/settings_dao.dart';
import '../../../core/db/daos/transactions_dao.dart';
import '../../../core/db/db_providers.dart';
import '../domain/entry_draft.dart';

enum EntrySaveError { notSignedIn, accountMissing, currencyMismatch, transferCurrencyDiffers }

class EntrySaveException implements Exception {
  const EntrySaveException(this.error);
  final EntrySaveError error;

  @override
  String toString() => 'EntrySaveException($error)';
}

/// Saves expenses, income and transfers to the local database (offline; synced in Phase 3).
class TransactionsRepository {
  TransactionsRepository(
    this._transactions,
    this._accounts,
    this._settings, {
    DateTime Function()? clock,
    Uuid? uuid,
  }) : _clock = clock ?? DateTime.now,
       _uuid = uuid ?? const Uuid();

  final TransactionsDao _transactions;
  final AccountsDao _accounts;
  final SettingsDao _settings;
  final DateTime Function() _clock;
  final Uuid _uuid;

  /// Saves the entry and returns its id. The amount must be in the account's currency.
  Future<String> create(EntryInput input) async {
    final settings = await _settings.get();
    final profileId = settings.currentProfileId;
    if (profileId == null) throw const EntrySaveException(EntrySaveError.notSignedIn);
    final account = await _accounts.findById(input.accountId);
    if (account == null || account.ownerProfileId != profileId) {
      throw const EntrySaveException(EntrySaveError.accountMissing);
    }
    if (account.currency != input.amount.currency.code) {
      throw const EntrySaveException(EntrySaveError.currencyMismatch);
    }
    final toId = input.toAccountId;
    if (toId != null) {
      // Both legs are your own accounts in one currency; the database also rejects a
      // transfer to the same account. Cross-currency transfers aren't supported yet.
      final to = await _accounts.findById(toId);
      if (to == null || to.ownerProfileId != profileId || toId == account.id) {
        throw const EntrySaveException(EntrySaveError.accountMissing);
      }
      if (to.currency != account.currency) {
        throw const EntrySaveException(EntrySaveError.transferCurrencyDiffers);
      }
    }

    final now = _clock();
    final day = input.occurredOn;
    // Today keeps the current time; another day is pinned to noon so it stays on that date.
    final isToday = day.year == now.year && day.month == now.month && day.day == now.day;
    final occurredAt = isToday ? now : DateTime(day.year, day.month, day.day, 12);
    final id = _uuid.v4();
    await _transactions.insertTransaction(
      TransactionsCompanion.insert(
        id: id,
        profileId: profileId,
        type: input.type.txnType,
        accountId: input.accountId,
        toAccountId: Value(input.toAccountId),
        amount: input.amount.minor,
        currency: Value(account.currency),
        occurredOn: isoDate(day),
        occurredAt: occurredAt.toUtc(),
        method: Value(input.method),
        categoryId: Value(input.categoryId),
        purpose: Value(input.purpose),
        note: Value(input.note),
        createdBy: Value(profileId),
        createdAt: now.toUtc(),
        updatedAt: now.toUtc(),
        deviceId: Value(settings.installId),
      ),
    );
    return id;
  }

  /// Undo right after saving: a soft delete, like any other delete (TXN-06).
  Future<void> undoCreate(String id) => _transactions.softDelete(id, at: _clock().toUtc());
}

final transactionsRepositoryProvider = Provider<TransactionsRepository>(
  (ref) => TransactionsRepository(
    ref.watch(transactionsDaoProvider),
    ref.watch(accountsDaoProvider),
    ref.watch(settingsDaoProvider),
  ),
);
