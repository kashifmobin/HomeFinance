import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/daos/transaction_query.dart';
import '../../../core/db/db_providers.dart';
import '../../accounts/domain/accounts_providers.dart';
import 'entry_draft.dart';

/// Most entries the list shows at once; narrowing the search reaches older ones.
const int entryListLimit = 200;

/// The search text and filters on the Activity screen (TXN-09). Kept for the session.
class EntryQueryController extends Notifier<TransactionQuery> {
  @override
  TransactionQuery build() => const TransactionQuery();

  /// [categoryIds] are the categories whose shown (translated) name contains [text].
  void setText(String text, Set<String> categoryIds) =>
      state = state.copyWith(text: text, textCategoryIds: categoryIds);

  void setFilters(TransactionQuery filters) =>
      state = filters.copyWith(text: state.text, textCategoryIds: state.textCategoryIds);

  void clearFilters() => state = state.onlyText;
}

final entryQueryProvider = NotifierProvider<EntryQueryController, TransactionQuery>(
  EntryQueryController.new,
);

/// Entries matching the current query, newest first, from Drift.
final entrySearchResultsProvider = StreamProvider.autoDispose<List<TransactionRow>>((ref) {
  final profileId = ref.watch(currentProfileIdProvider);
  if (profileId == null) return Stream.value(const []);
  final query = ref.watch(entryQueryProvider);
  return ref.watch(transactionsDaoProvider).watchSearch(profileId, query, limit: entryListLimit);
});

/// First and last day of the month containing [day], as `YYYY-MM-DD`.
({String from, String to}) monthRange(DateTime day) {
  final first = DateTime(day.year, day.month);
  final last = DateTime(day.year, day.month + 1, 0);
  return (from: isoDate(first), to: isoDate(last));
}

/// How far back favourites look (FAST-02).
const Duration favouritesWindow = Duration(days: 90);

/// Repeat entries of [type] suggested from history, most used first.
final repeatSuggestionsProvider = FutureProvider.autoDispose
    .family<List<({TransactionRow template, int uses})>, EntryType>((ref, type) async {
      final profileId = ref.watch(currentProfileIdProvider);
      if (profileId == null) return const [];
      final since = isoDate(DateTime.now().subtract(favouritesWindow));
      return ref
          .watch(transactionsDaoProvider)
          .repeatSuggestions(profileId, type: type.txnType, since: since);
    });
