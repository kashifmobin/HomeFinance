import 'package:meta/meta.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/ledger_enums.dart';
import '../../accounts/domain/account_kind.dart';
import 'entry_draft.dart';

/// What quick add starts with (FAST-01): the last entry of the same type, if its account and
/// category are still usable; otherwise the first open account, its usual method and no
/// category. No guessing from the time of day yet.
@immutable
class QuickAddDefaults {
  const QuickAddDefaults({required this.account, required this.method, this.category});

  final AccountRow? account;
  final PayMethod method;
  final CategoryRow? category;

  static QuickAddDefaults resolve({
    required TransactionRow? last,
    required List<AccountRow> openAccounts,
    required Map<String, CategoryRow> categories,
  }) {
    AccountRow? account;
    if (last != null) {
      for (final a in openAccounts) {
        if (a.id == last.accountId) account = a;
      }
    }
    final lastStillValid = account != null;
    account ??= openAccounts.isEmpty ? null : openAccounts.first;

    final category = !lastStillValid || last?.categoryId == null
        ? null
        : categories[last!.categoryId];
    final usableCategory = category != null && category.archivedAt == null ? category : null;

    final method = lastStillValid
        ? last!.method
        : (account == null
              ? PayMethod.cash
              : defaultMethodFor(AccountKind.of(account.type, account.provider)));
    return QuickAddDefaults(account: account, method: method, category: usableCategory);
  }
}
