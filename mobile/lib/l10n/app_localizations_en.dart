// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Home Ledger';

  @override
  String get homeTitle => 'Home';

  @override
  String get homeEmptyTitle => 'No entries yet';

  @override
  String get homeEmptyBody => 'Your spending, savings and gifts will show up here.';

  @override
  String get languageTitle => 'Choose your language';

  @override
  String get languageChangeLater => 'You can change this later.';

  @override
  String get languageNameEnglish => 'English';

  @override
  String get languageNameUrdu => 'اردو';

  @override
  String get homeLanguageTooltip => 'Language';
}
