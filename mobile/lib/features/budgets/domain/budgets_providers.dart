import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/daos/budgets_dao.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/money/currency.dart';
import '../../accounts/domain/accounts_providers.dart';
import '../../transactions/domain/entry_search.dart';

/// The signed-in profile's currency (budgets are in it).
final profileCurrencyProvider = StreamProvider<Currency>((ref) {
  final profileId = ref.watch(currentProfileIdProvider);
  if (profileId == null) return Stream.value(Currency.pkr);
  return ref
      .watch(profilesDaoProvider)
      .watchById(profileId)
      .map((p) => Currency.tryFromCode(p?.currency ?? 'PKR') ?? Currency.pkr);
});

/// Budgets in force this month and what has been spent, live from Drift.
final thisMonthBudgetsProvider = StreamProvider.autoDispose<List<BudgetUsage>>((ref) {
  final profileId = ref.watch(currentProfileIdProvider);
  if (profileId == null) return Stream.value(const []);
  final currency = ref.watch(profileCurrencyProvider).value ?? Currency.pkr;
  final month = monthRange(DateTime.now());
  return ref
      .watch(budgetsDaoProvider)
      .watchMonth(profileId, monthStart: month.from, monthEnd: month.to, currency: currency.code);
});
