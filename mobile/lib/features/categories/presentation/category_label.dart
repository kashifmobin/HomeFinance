import '../../../core/db/app_database.dart';
import '../../../l10n/app_localizations.dart';

/// The name to show for a category in the current language.
///
/// Default categories are translated by their `system_key`; a user's own categories (and any
/// key this app version doesn't know yet) show the stored `name`.
String categoryLabel(AppLocalizations l10n, CategoryRow category) {
  final key = category.systemKey;
  if (key == null) return category.name;
  final translated = l10n.categorySystemName(key);
  return translated.isEmpty ? category.name : translated;
}
