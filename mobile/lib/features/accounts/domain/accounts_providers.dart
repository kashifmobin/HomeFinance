import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/daos/accounts_dao.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';

/// The signed-in profile, from local settings (null when signed out).
final currentProfileIdProvider = Provider<String?>(
  (ref) => ref.watch(appSettingsProvider.select((s) => s.value?.currentProfileId)),
);

/// The signed-in profile's accounts with live balances (ACC-02), straight from Drift.
final accountBalancesProvider = StreamProvider<List<AccountBalance>>((ref) {
  final profileId = ref.watch(currentProfileIdProvider);
  if (profileId == null) return Stream.value(const []);
  return ref.watch(accountsDaoProvider).watchBalances(profileId);
});

/// Total balance per currency, derived from [accountBalancesProvider].
final accountTotalsProvider = Provider<AsyncValue<Map<Currency, Money>>>(
  (ref) => ref.watch(accountBalancesProvider).whenData(sumBalances),
);

/// One account, for the edit screen.
final accountByIdProvider = FutureProvider.autoDispose.family<AccountRow?, String>(
  (ref, id) => ref.watch(accountsDaoProvider).findById(id),
);
