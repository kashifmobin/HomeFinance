import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/db/daos/budgets_dao.dart';
import '../../../core/db/daos/settings_dao.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/money/money.dart';
import '../../transactions/domain/entry_search.dart';

/// Sets and removes monthly budgets (BUD-01) in the local database.
///
/// A change applies from the current month onwards; earlier months keep the budget they had.
class BudgetsRepository {
  BudgetsRepository(this._budgets, this._settings, {DateTime Function()? clock, Uuid? uuid})
    : _clock = clock ?? DateTime.now,
      _uuid = uuid ?? const Uuid();

  final BudgetsDao _budgets;
  final SettingsDao _settings;
  final DateTime Function() _clock;
  final Uuid _uuid;

  /// Sets the budget for [categoryId] (null = the month's total) from this month on.
  Future<void> set(String? categoryId, Money amount) {
    if (!amount.isPositive) throw ArgumentError.value(amount, 'amount', 'must be above zero');
    return _write(categoryId, amount.minor);
  }

  /// No budget for [categoryId] from this month on (earlier months are kept).
  Future<void> remove(String? categoryId) => _write(categoryId, 0);

  Future<void> _write(String? categoryId, int minor) async {
    final settings = await _settings.get();
    final profileId = settings.currentProfileId;
    if (profileId == null) throw StateError('Not signed in');
    final now = _clock();
    await _budgets.setFrom(
      profileId: profileId,
      categoryId: categoryId,
      periodStart: monthRange(now).from,
      amount: minor,
      at: now,
      newId: _uuid.v4,
      deviceId: settings.installId,
    );
  }
}

final budgetsRepositoryProvider = Provider<BudgetsRepository>(
  (ref) => BudgetsRepository(ref.watch(budgetsDaoProvider), ref.watch(settingsDaoProvider)),
);
