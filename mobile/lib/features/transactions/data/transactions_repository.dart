import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/daos/accounts_dao.dart';
import '../../../core/db/daos/settings_dao.dart';
import '../../../core/db/daos/transactions_dao.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/db/tables/ledger_enums.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../domain/entry_draft.dart';

enum EntrySaveError {
  notSignedIn,
  accountMissing,
  currencyMismatch,
  transferCurrencyDiffers,
  notFound,
}

class EntrySaveException implements Exception {
  const EntrySaveException(this.error);
  final EntrySaveError error;

  @override
  String toString() => 'EntrySaveException($error)';
}

/// A saved entry with its tags, for editing.
typedef StoredEntry = ({TransactionRow row, List<String> tags});

/// Saves expenses, income and transfers to the local database (offline; synced in Phase 3).
/// A transaction and its tags are written in one database transaction.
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
    final ctx = await _check(input);
    final now = _clock();
    final id = _uuid.v4();
    await _transactions.transaction(() async {
      await _transactions.insertTransaction(
        TransactionsCompanion.insert(
          id: id,
          profileId: ctx.profileId,
          type: input.type.txnType,
          accountId: input.accountId,
          toAccountId: Value(input.toAccountId),
          amount: input.amount.minor,
          currency: Value(ctx.currency),
          occurredOn: isoDate(input.occurredOn),
          occurredAt: _occurredAt(input.occurredOn, now).toUtc(),
          method: Value(input.method),
          methodLabel: Value(input.methodLabel),
          categoryId: Value(input.categoryId),
          purpose: Value(input.purpose),
          note: Value(input.note),
          counterparty: Value(input.counterparty),
          createdBy: Value(ctx.profileId),
          createdAt: now.toUtc(),
          updatedAt: now.toUtc(),
          deviceId: Value(ctx.deviceId),
        ),
      );
      await _saveTags(id, ctx, input.tags, now);
    });
    return id;
  }

  /// Saves a copy of [template] for [day] (default today): a favourite tapped once (FAST-02).
  /// Same checks as [create]; tags are not copied.
  Future<String> repeat(TransactionRow template, {DateTime? day}) {
    final now = _clock();
    final type = switch (template.type) {
      TxnType.income => EntryType.income,
      TxnType.transfer => EntryType.transfer,
      _ => EntryType.expense,
    };
    final currency = Currency.tryFromCode(template.currency) ?? Currency.pkr;
    return create(
      EntryInput(
        type: type,
        amount: Money.minor(template.amount, currency),
        accountId: template.accountId,
        toAccountId: template.toAccountId,
        method: template.method,
        methodLabel: template.methodLabel,
        purpose: template.purpose,
        occurredOn: day ?? DateTime(now.year, now.month, now.day),
        categoryId: template.categoryId,
        note: template.note,
        counterparty: template.counterparty,
      ),
    );
  }

  /// Copies several entries to [day] at once ("same as yesterday"), all or none.
  Future<List<String>> repeatMany(List<TransactionRow> templates, {required DateTime day}) =>
      _transactions.transaction(() async {
        final ids = <String>[];
        for (final t in templates) {
          ids.add(await repeat(t, day: day));
        }
        return ids;
      });

  /// Undoes [repeatMany].
  Future<void> deleteMany(List<String> ids) => _transactions.transaction(() async {
    for (final id in ids) {
      await delete(id);
    }
  });

  /// Edits an entry (TXN-06): same checks as [create], bumps `version`.
  Future<void> update(String id, EntryInput input) async {
    final current = await _transactions.findById(id);
    if (current == null) throw const EntrySaveException(EntrySaveError.notFound);
    final ctx = await _check(input);
    final now = _clock();
    final sameDay = current.occurredOn == isoDate(input.occurredOn);
    await _transactions.transaction(() async {
      final ok = await _transactions.updateTransaction(
        id,
        TransactionsCompanion(
          type: Value(input.type.txnType),
          accountId: Value(input.accountId),
          toAccountId: Value(input.toAccountId),
          amount: Value(input.amount.minor),
          currency: Value(ctx.currency),
          occurredOn: Value(isoDate(input.occurredOn)),
          // Keep the original time unless the day changed.
          occurredAt: sameDay
              ? const Value.absent()
              : Value(_occurredAt(input.occurredOn, now).toUtc()),
          method: Value(input.method),
          methodLabel: Value(input.methodLabel),
          categoryId: Value(input.categoryId),
          purpose: Value(input.purpose),
          note: Value(input.note),
          counterparty: Value(input.counterparty),
          updatedAt: Value(now.toUtc()),
          deviceId: Value(ctx.deviceId),
        ),
      );
      if (!ok) throw const EntrySaveException(EntrySaveError.notFound);
      await _saveTags(id, ctx, input.tags, now);
    });
  }

  Future<StoredEntry?> load(String id) async {
    final row = await _transactions.findById(id);
    if (row == null) return null;
    return (row: row, tags: await _transactions.tagsOf(id));
  }

  /// Soft delete (TXN-06); balances update at once. [restore] is the undo.
  Future<bool> delete(String id) => _transactions.softDelete(id, at: _clock().toUtc());

  Future<bool> restore(String id) => _transactions.restore(id, at: _clock().toUtc());

  /// Undo right after saving a new entry.
  Future<void> undoCreate(String id) => delete(id);

  Future<void> _saveTags(String id, _Ctx ctx, List<String> tags, DateTime now) =>
      _transactions.replaceTags(
        id,
        profileId: ctx.profileId,
        tags: tags,
        at: now,
        newId: _uuid.v4,
        deviceId: ctx.deviceId,
      );

  /// Today keeps the current time; another day is pinned to noon so it stays on that date.
  static DateTime _occurredAt(DateTime day, DateTime now) {
    final isToday = day.year == now.year && day.month == now.month && day.day == now.day;
    return isToday ? now : DateTime(day.year, day.month, day.day, 12);
  }

  Future<_Ctx> _check(EntryInput input) async {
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
    return _Ctx(profileId, settings.installId, account.currency);
  }
}

class _Ctx {
  const _Ctx(this.profileId, this.deviceId, this.currency);
  final String profileId;
  final String deviceId;
  final String currency;
}

final transactionsRepositoryProvider = Provider<TransactionsRepository>(
  (ref) => TransactionsRepository(
    ref.watch(transactionsDaoProvider),
    ref.watch(accountsDaoProvider),
    ref.watch(settingsDaoProvider),
  ),
);
