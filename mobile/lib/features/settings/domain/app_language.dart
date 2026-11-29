import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/daos/settings_dao.dart';
import '../../../core/db/db_providers.dart';

/// Languages the app ships in (SET-01). [code] is what `app_settings.locale` stores.
enum AppLanguage {
  english('en'),
  urdu('ur');

  const AppLanguage(this.code);
  final String code;

  static AppLanguage? fromCode(String? code) => values.where((l) => l.code == code).firstOrNull;
}

/// Saves the language choice locally; the app switches as soon as the settings row changes.
class LanguageActions {
  const LanguageActions(this._settings);
  final SettingsDao _settings;

  Future<void> choose(AppLanguage language) => _settings.setLocale(language.code);
}

final languageActionsProvider = Provider<LanguageActions>(
  (ref) => LanguageActions(ref.watch(settingsDaoProvider)),
);
