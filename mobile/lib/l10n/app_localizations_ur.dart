// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class AppLocalizationsUr extends AppLocalizations {
  AppLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get appTitle => 'ہوم لیجر';

  @override
  String get homeTitle => 'ہوم';

  @override
  String get homeEmptyTitle => 'ابھی کوئی اندراج نہیں';

  @override
  String get homeEmptyBody => 'آپ کے اخراجات، بچت اور تحائف یہاں نظر آئیں گے۔';

  @override
  String get languageTitle => 'اپنی زبان منتخب کریں';

  @override
  String get languageChangeLater => 'آپ اسے بعد میں بدل سکتے ہیں۔';

  @override
  String get languageNameEnglish => 'English';

  @override
  String get languageNameUrdu => 'اردو';

  @override
  String get languageTooltip => 'زبان';

  @override
  String get signInTitle => 'ہوم لیجر میں سائن اِن کریں';

  @override
  String get signInBody =>
      'ہم آپ کو 6 ہندسوں کا کوڈ ای میل کریں گے۔ نئے ہیں؟ اسی کوڈ سے آپ کا اکاؤنٹ بن جائے گا۔';

  @override
  String get signInEmailLabel => 'ای میل';

  @override
  String get signInEmailInvalid => 'ای میل ایڈریس درج کریں، جیسے name@example.com';

  @override
  String get signInSendCode => 'کوڈ بھیجیں';

  @override
  String get signInOr => 'یا';

  @override
  String get signInGoogle => 'Google کے ساتھ جاری رکھیں';

  @override
  String get codeTitle => 'کوڈ درج کریں';

  @override
  String codeBody(String email) {
    return 'ہم نے 6 ہندسوں کا کوڈ $email پر بھیجا ہے۔ یہ 5 منٹ میں ختم ہو جائے گا۔';
  }

  @override
  String get codeLabel => '6 ہندسوں کا کوڈ';

  @override
  String get codeIncomplete => 'پورے 6 ہندسے درج کریں۔';

  @override
  String get codeVerify => 'سائن اِن کریں';

  @override
  String codeResendIn(int seconds) {
    return '$seconds سیکنڈ بعد نیا کوڈ منگوائیں';
  }

  @override
  String get codeResend => 'نیا کوڈ منگوائیں';

  @override
  String get codeResent => 'نیا کوڈ بھیج دیا گیا۔ اپنی ای میل دیکھیں۔';

  @override
  String get codeChangeEmail => 'دوسری ای میل استعمال کریں';

  @override
  String get authErrorInvalidCode =>
      'یہ کوڈ غلط ہے یا اس کی مدت ختم ہو گئی ہے۔ تازہ ترین ای میل دیکھیں یا نیا کوڈ منگوائیں۔';

  @override
  String get authErrorLocked => 'بہت زیادہ غلط کوڈ۔ سائن اِن 15 منٹ کے لیے روک دیا گیا ہے۔';

  @override
  String get authErrorTooMany => 'بہت زیادہ کوششیں۔ ایک منٹ رکیں، پھر دوبارہ کوشش کریں۔';

  @override
  String get authErrorEmailUnavailable => 'ہم ای میل نہیں بھیج سکے۔ چند منٹ بعد دوبارہ کوشش کریں۔';

  @override
  String get authErrorNetwork =>
      'ہوم لیجر سے رابطہ نہیں ہو سکا۔ انٹرنیٹ کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get authErrorGoogle =>
      'Google سے سائن اِن نہیں ہو سکا۔ دوبارہ کوشش کریں یا ای میل استعمال کریں۔';

  @override
  String get authErrorUnknown => 'ہماری طرف سے کوئی مسئلہ ہوا۔ دوبارہ کوشش کریں۔';

  @override
  String get homeMenuTooltip => 'مزید اختیارات';

  @override
  String get signOut => 'سائن آؤٹ کریں';

  @override
  String get signOutConfirmTitle => 'ہوم لیجر سے سائن آؤٹ کریں؟';

  @override
  String get signOutConfirmBody =>
      'آپ کے اندراجات اسی فون پر رہیں گے۔ ایپ استعمال کرنے کے لیے دوبارہ سائن اِن کریں۔';

  @override
  String get signOutCancel => 'سائن اِن رہیں';
}
