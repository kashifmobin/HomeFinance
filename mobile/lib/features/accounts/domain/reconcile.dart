import '../../../core/db/app_database.dart';

/// How long until an account's balance is worth checking again (FAST-12).
const Duration reconcileEvery = Duration(days: 7);

/// Whether to ask "Still right?" for [account]: never checked and older than
/// [reconcileEvery], or last checked that long ago. Archived accounts are never asked.
bool reconcileDue(AccountRow account, DateTime now) {
  if (account.archivedAt != null) return false;
  final since = account.reconciledAt ?? account.createdAt;
  return now.toUtc().difference(since.toUtc()) >= reconcileEvery;
}
