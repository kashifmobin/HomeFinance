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

  @override
  String get homeMenuAppLock => 'ایپ لاک';

  @override
  String get appLockTitle => 'ایپ لاک';

  @override
  String get appLockIntro => 'ہوم لیجر کھولتے وقت، اور ایک منٹ بعد واپس آنے پر پن مانگیں۔';

  @override
  String get appLockSetPin => 'پن مقرر کریں';

  @override
  String get appLockNewPinLabel => 'نیا پن (4 سے 6 ہندسے)';

  @override
  String get appLockConfirmPinLabel => 'پن دوبارہ درج کریں';

  @override
  String get appLockPinInvalid => '4 سے 6 ہندسے استعمال کریں۔';

  @override
  String get appLockPinMismatch => 'دونوں پن ایک جیسے نہیں۔ نیا پن دوبارہ درج کریں۔';

  @override
  String get appLockNext => 'آگے';

  @override
  String get appLockTurnOn => 'ایپ لاک آن کریں';

  @override
  String get appLockOnStatus => 'ایپ لاک آن ہے';

  @override
  String get appLockBiometricSwitch => 'فنگر پرنٹ سے کھولیں';

  @override
  String get appLockBiometricUnavailable =>
      'یہاں فنگر پرنٹ استعمال کرنے کے لیے پہلے فون کی سیٹنگز میں اسے سیٹ کریں۔';

  @override
  String get appLockTurnOff => 'ایپ لاک بند کریں';

  @override
  String get appLockTurnOffTitle => 'ایپ لاک بند کریں؟';

  @override
  String get appLockTurnOffBody => 'بند کرنے کے لیے اپنا پن درج کریں۔';

  @override
  String get appLockTurnOffConfirm => 'بند کریں';

  @override
  String get appLockKeepOn => 'آن رہنے دیں';

  @override
  String get appLockWrongPin => 'یہ پن غلط ہے۔';

  @override
  String get appLockTurnedOn => 'ایپ لاک آن ہو گیا۔';

  @override
  String get appLockTurnedOff => 'ایپ لاک بند ہو گیا۔';

  @override
  String get lockTitle => 'اپنا پن درج کریں';

  @override
  String get lockPinLabel => 'پن';

  @override
  String get lockUnlock => 'کھولیں';

  @override
  String get lockUseBiometric => 'فنگر پرنٹ استعمال کریں';

  @override
  String get lockBiometricReason => 'ہوم لیجر کھولیں';

  @override
  String lockWrongPin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'غلط پن۔ تھوڑی دیر رکنے سے پہلے $count کوششیں باقی ہیں۔',
      one: 'غلط پن۔ تھوڑی دیر رکنے سے پہلے ایک کوشش باقی ہے۔',
    );
    return '$_temp0';
  }

  @override
  String lockWaitSeconds(int seconds) {
    return 'بہت زیادہ غلط کوششیں۔ $seconds سیکنڈ بعد دوبارہ کوشش کریں۔';
  }

  @override
  String lockWaitMinutes(int minutes) {
    return 'بہت زیادہ غلط کوششیں۔ $minutes منٹ بعد دوبارہ کوشش کریں۔';
  }

  @override
  String get lockForgotPin => 'پن بھول گئے؟';

  @override
  String get lockForgotTitle => 'پن دوبارہ بنانے کے لیے سائن آؤٹ کریں؟';

  @override
  String get lockForgotBody =>
      'آپ ای میل یا Google سے دوبارہ سائن اِن کریں گے، پھر نیا پن مقرر کر سکیں گے۔ آپ کے اندراجات اسی فون پر رہیں گے۔';

  @override
  String get lockForgotCancel => 'واپس جائیں';

  @override
  String categorySystemName(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'food_groceries': 'کھانا اور سودا سلف',
      'eating_out': 'باہر کھانا',
      'transport_fuel': 'سفر اور پیٹرول',
      'utilities': 'یوٹیلٹی بل',
      'rent': 'کرایہ',
      'education': 'تعلیم',
      'health': 'صحت',
      'home_maintenance': 'گھر کی مرمت',
      'clothing': 'کپڑے',
      'entertainment': 'تفریح',
      'family_gifts': 'خاندان اور تحفے',
      'charity': 'صدقہ، خیرات اور زکوٰۃ',
      'savings': 'بچت',
      'debt_repayment': 'قرض کی ادائیگی',
      'other_expense': 'دیگر',
      'salary': 'تنخواہ',
      'business': 'کاروبار',
      'pocket_money': 'جیب خرچ',
      'gift_eidi': 'تحفہ / عیدی',
      'refund': 'رقم کی واپسی',
      'loan_received': 'ملا ہوا قرض',
      'other_income': 'دیگر',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get homeMenuAccounts => 'اکاؤنٹس';

  @override
  String get accountsTitle => 'اکاؤنٹس';

  @override
  String get accountsTotalLabel => 'کل بیلنس';

  @override
  String get accountsAdd => 'اکاؤنٹ شامل کریں';

  @override
  String get accountsEmptyTitle => 'بتائیں آپ کے پیسے کہاں ہیں';

  @override
  String get accountsEmptyBody =>
      'اپنے بٹوے کی نقدی سے شروع کریں، پھر بینک اکاؤنٹ، JazzCash یا Easypaisa شامل کریں۔';

  @override
  String accountKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'cash': 'نقد',
      'bank': 'بینک',
      'jazzcash': 'JazzCash',
      'easypaisa': 'Easypaisa',
      'nayapay': 'NayaPay',
      'sadapay': 'SadaPay',
      'otherWallet': 'دوسرا والٹ',
      'card': 'کارڈ',
      'gullak': 'گلک',
      'other': 'اکاؤنٹ',
    });
    return '$_temp0';
  }

  @override
  String get accountNewTitle => 'نیا اکاؤنٹ';

  @override
  String get accountEditTitle => 'اکاؤنٹ میں تبدیلی';

  @override
  String get accountKindLabel => 'قسم';

  @override
  String get accountNameLabel => 'نام';

  @override
  String get accountProviderLabel => 'بینک یا والٹ کا نام (اختیاری)';

  @override
  String get accountLast4Label => 'آخری 4 ہندسے (اختیاری)';

  @override
  String get accountLast4Help => 'صرف آخری 4، پورا نمبر کبھی نہیں۔';

  @override
  String get accountOpeningLabel => 'اس وقت بیلنس';

  @override
  String get accountOpeningHelp =>
      'آج اس میں کتنے پیسے ہیں۔ کارڈ پر واجب رقم کے لیے منفی کا نشان لگائیں۔';

  @override
  String get accountOpeningLocked =>
      'اس اکاؤنٹ میں اندراجات موجود ہیں، اس لیے اس کا ابتدائی بیلنس اور کرنسی تبدیل نہیں ہو سکتے۔';

  @override
  String get accountCurrencyLabel => 'کرنسی';

  @override
  String get accountSave => 'اکاؤنٹ محفوظ کریں';

  @override
  String get accountSaved => 'اکاؤنٹ محفوظ ہو گیا';

  @override
  String get accountErrorNameRequired => 'نام لکھیں';

  @override
  String get accountErrorNameTooLong => '60 حروف یا اس سے کم استعمال کریں';

  @override
  String get accountErrorAmount => 'رقم اس طرح لکھیں: 1,500 یا 1500.50';

  @override
  String get accountErrorLast4 => 'بالکل 4 ہندسے لکھیں';

  @override
  String get accountErrorNotFound => 'یہ اکاؤنٹ ہٹا دیا گیا ہے۔';

  @override
  String get accountErrorNotSignedIn => 'محفوظ کرنے کے لیے دوبارہ سائن اِن کریں۔';

  @override
  String accountTileSemantics(String name, String kind, String amount) {
    return '$name، $kind، بیلنس $amount';
  }

  @override
  String get homeAddEntry => 'اندراج شامل کریں';

  @override
  String get entryTitle => 'نیا اندراج';

  @override
  String entryType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'expense': 'خرچ',
      'income': 'آمدنی',
      'transfer': 'منتقلی',
      'other': 'اندراج',
    });
    return '$_temp0';
  }

  @override
  String get entryAmountLabel => 'رقم';

  @override
  String get entryAccountLabel => 'اکاؤنٹ';

  @override
  String get entryCategoryLabel => 'زمرہ';

  @override
  String get entryUncategorized => 'بغیر زمرہ';

  @override
  String get entryMethodLabel => 'ادائیگی کا طریقہ';

  @override
  String payMethod(String method) {
    String _temp0 = intl.Intl.selectLogic(method, {
      'cash': 'نقد',
      'card': 'کارڈ',
      'cardOnline': 'کارڈ (آن لائن)',
      'raast': 'Raast',
      'nayapay': 'NayaPay',
      'sadapay': 'SadaPay',
      'bankTransfer': 'بینک ٹرانسفر',
      'jazzcash': 'JazzCash',
      'easypaisa': 'Easypaisa',
      'otherOnline': 'دیگر آن لائن',
      'other': 'دیگر',
    });
    return '$_temp0';
  }

  @override
  String get entryDateLabel => 'تاریخ';

  @override
  String get entryToday => 'آج';

  @override
  String get entryYesterday => 'کل';

  @override
  String get entryPurposeLabel => 'یہ رقم';

  @override
  String entryPurpose(String purpose) {
    String _temp0 = intl.Intl.selectLogic(purpose, {
      'spend': 'خرچ کی',
      'save': 'بچائی',
      'give': 'خیرات میں دی',
      'other': 'خرچ کی',
    });
    return '$_temp0';
  }

  @override
  String get entryNoteLabel => 'نوٹ: کس لیے تھا؟';

  @override
  String get entrySave => 'محفوظ کریں';

  @override
  String entrySaved(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'expense': 'خرچ محفوظ ہو گیا',
      'income': 'آمدنی محفوظ ہو گئی',
      'transfer': 'منتقلی محفوظ ہو گئی',
      'other': 'محفوظ ہو گیا',
    });
    return '$_temp0';
  }

  @override
  String get entryUndo => 'واپس لیں';

  @override
  String get entryErrorAmountRequired => 'رقم لکھیں';

  @override
  String get entryErrorAmountNotPositive => 'صفر سے زیادہ رقم لکھیں';

  @override
  String get entryErrorAccountRequired => 'اکاؤنٹ منتخب کریں';

  @override
  String get entryErrorNoteTooLong => 'نوٹ 500 حروف سے کم رکھیں';

  @override
  String get entryErrorAccountMissing => 'وہ اکاؤنٹ ہٹا دیا گیا ہے۔ کوئی اور منتخب کریں۔';

  @override
  String get entryNoAccountsTitle => 'پہلے اکاؤنٹ شامل کریں';

  @override
  String get entryNoAccountsBody =>
      'ہر اندراج کسی اکاؤنٹ سے نکلتا یا اس میں جاتا ہے، جیسے نقد یا JazzCash۔';

  @override
  String get entryFromAccountLabel => 'کس اکاؤنٹ سے';

  @override
  String get entryToAccountLabel => 'کس اکاؤنٹ میں';

  @override
  String get entryErrorToAccountRequired => 'منتخب کریں کہ رقم کہاں جائے گی';

  @override
  String get entryErrorSameAccount => 'دو مختلف اکاؤنٹ منتخب کریں';

  @override
  String get entryErrorCurrencyDiffers => 'دونوں اکاؤنٹس کی کرنسی ایک ہونی چاہیے';

  @override
  String get entryTransferNeedsTwo => 'رقم منتقل کرنے کے لیے دوسرا اکاؤنٹ شامل کریں۔';

  @override
  String get homeMenuActivity => 'سرگرمی';

  @override
  String get activityTitle => 'سرگرمی';

  @override
  String get activityEmptyTitle => 'ابھی کوئی اندراج نہیں';

  @override
  String get activityEmptyBody => 'آپ کے خرچ، آمدنی اور منتقلیاں یہاں نظر آئیں گی۔';

  @override
  String activityTransfer(String from, String to) {
    return '$from سے $to';
  }

  @override
  String activityRowSemantics(String title, String amount, String account) {
    return '$title، $amount، $account';
  }

  @override
  String get entryEditTitle => 'اندراج میں تبدیلی';

  @override
  String get entryDelete => 'اندراج حذف کریں';

  @override
  String get entryDeleted => 'اندراج حذف ہو گیا';

  @override
  String get entryChangesSaved => 'تبدیلیاں محفوظ ہو گئیں';

  @override
  String get entryCounterpartyLabel => 'کون یا کہاں (اختیاری)';

  @override
  String get entryTagsLabel => 'ٹیگز (اختیاری)';

  @override
  String get entryTagsHelp => 'کوما سے الگ کریں، جیسے عید، اسکول';

  @override
  String entryTagRemove(String tag) {
    return 'ٹیگ $tag ہٹائیں';
  }

  @override
  String get entryErrorTooManyTags => 'زیادہ سے زیادہ 10 ٹیگ استعمال کریں';

  @override
  String get entryErrorTagTooLong => 'ہر ٹیگ 30 حروف سے کم رکھیں';

  @override
  String get entryErrorCounterpartyTooLong => 'اسے 100 حروف سے کم رکھیں';

  @override
  String get entryErrorNotFound => 'یہ اندراج ہٹا دیا گیا ہے۔';

  @override
  String get activitySearchHint => 'نوٹ، جگہ، ٹیگ یا زمرہ تلاش کریں';

  @override
  String get activitySearchClear => 'تلاش صاف کریں';

  @override
  String get activityFilters => 'فلٹر';

  @override
  String activityFiltersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فلٹر، $count لگے ہوئے',
      one: 'فلٹر، 1 لگا ہوا',
    );
    return '$_temp0';
  }

  @override
  String get activityClearFilters => 'فلٹر ہٹائیں';

  @override
  String get activityNoMatchesTitle => 'کوئی اندراج نہیں ملا';

  @override
  String get activityNoMatchesBody => 'دوسرے الفاظ آزمائیں یا کم فلٹر لگائیں۔';

  @override
  String get activityShowingLatest =>
      'تازہ ترین 200 دکھائے جا رہے ہیں۔ پرانے اندراج دیکھنے کے لیے تلاش محدود کریں۔';

  @override
  String get filterTypeLabel => 'قسم';

  @override
  String get filterDateAny => 'کوئی بھی وقت';

  @override
  String get filterThisMonth => 'اس مہینے';

  @override
  String get filterLastMonth => 'پچھلے مہینے';

  @override
  String get filterCustomRange => 'تاریخیں منتخب کریں';

  @override
  String get filterCategoriesLabel => 'زمرے';

  @override
  String get filterMethodsLabel => 'ادائیگی کے طریقے';

  @override
  String get filterAmountMin => 'کم از کم';

  @override
  String get filterAmountMax => 'زیادہ سے زیادہ';

  @override
  String get filterTagLabel => 'ٹیگ';

  @override
  String get filterShowResults => 'نتائج دکھائیں';

  @override
  String get filterClearAll => 'سب ہٹائیں';

  @override
  String get quickAddTitle => 'فوری اندراج';

  @override
  String get quickAddMoreDetails => 'مزید تفصیل';

  @override
  String get quickAddBackspace => 'آخری ہندسہ مٹائیں';

  @override
  String get quickAddDecimal => 'اعشاریہ';

  @override
  String quickAddAmountSemantics(String amount) {
    return 'رقم $amount';
  }

  @override
  String get quickAddNoteHint => 'نوٹ لکھیں';

  @override
  String get quickAddFavouritesLabel => 'آپ کے معمول کے';

  @override
  String quickAddFavourite(String label, String amount) {
    return '$label $amount';
  }

  @override
  String quickAddFavouriteSemantics(String label, String amount) {
    return '$label، $amount، ابھی دوبارہ شامل کریں';
  }

  @override
  String get entryMethodOtherNamed => 'دیگر، نام لکھیں';

  @override
  String get entryMethodNameTitle => 'اس ادائیگی کے طریقے کا نام';

  @override
  String get entryMethodNameHint => 'مثال کے طور پر: Meezan app';

  @override
  String get entryMethodNameSave => 'یہ نام استعمال کریں';

  @override
  String get entryErrorMethodLabelTooLong => 'نام 40 حروف سے کم رکھیں';

  @override
  String get quickAddLineHint => 'یا لکھیں: chai 150 jazzcash';

  @override
  String get quickAddLineLabel => 'اندراج لکھیں';

  @override
  String get reconcileCardTitle => 'کیا یہ اب بھی درست ہے؟';

  @override
  String reconcileCardBody(String account, String amount) {
    return 'ایپ میں آپ کے $account میں $amount ہیں۔';
  }

  @override
  String get reconcileYes => 'جی، درست ہے';

  @override
  String get reconcileFix => 'نہیں، درست کریں';

  @override
  String get reconcileTitle => 'بیلنس چیک کریں';

  @override
  String reconcileInApp(String amount) {
    return 'ایپ میں: $amount';
  }

  @override
  String get reconcileActualLabel => 'اس وقت اصل بیلنس';

  @override
  String get reconcileHelp =>
      'اگر فرق ہو تو اس فرق کے لیے ایک ایڈجسٹمنٹ شامل کی جائے گی۔ آپ کے پچھلے اندراج ویسے ہی رہیں گے۔';

  @override
  String get reconcileSave => 'بیلنس محفوظ کریں';

  @override
  String get reconcileConfirmed => 'بیلنس کی تصدیق ہو گئی';

  @override
  String reconcileAdjusted(String amount) {
    return 'بیلنس میں $amount کی تبدیلی کی گئی';
  }

  @override
  String get activityAdjustment => 'بیلنس ایڈجسٹمنٹ';

  @override
  String get activityDeleteAdjustment => 'یہ ایڈجسٹمنٹ حذف کریں';

  @override
  String get sameAsYesterday => 'کل جیسا';

  @override
  String get sameAsYesterdayTitle => 'کل کے خرچ';

  @override
  String get sameAsYesterdayBody => 'جو آج شامل نہیں کرنے، ان سے نشان ہٹا دیں۔';

  @override
  String sameAsYesterdayAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اندراج شامل کریں',
      one: '1 اندراج شامل کریں',
      zero: 'شامل کرنے کو کچھ نہیں',
    );
    return '$_temp0';
  }

  @override
  String sameAsYesterdayAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اندراج شامل ہو گئے',
      one: '1 اندراج شامل ہو گیا',
    );
    return '$_temp0';
  }

  @override
  String get homeMenuBudgets => 'بجٹ';

  @override
  String get budgetsTitle => 'بجٹ';

  @override
  String get budgetsEmptyTitle => 'اس مہینے کے خرچ کا منصوبہ بنائیں';

  @override
  String get budgetsEmptyBody =>
      'مہینے کا کل بجٹ مقرر کریں، پھر جن زمروں پر نظر رکھنی ہو ان کی حد لگائیں۔';

  @override
  String get budgetsSetTotal => 'مہینے کا بجٹ مقرر کریں';

  @override
  String get budgetsTotalName => 'مہینے کا کل';

  @override
  String get budgetsTotalHelp => 'بچائی گئی رقم کے سوا تمام خرچ شامل ہیں۔';

  @override
  String get budgetsByCategory => 'زمرے کے لحاظ سے';

  @override
  String get budgetsAddCategory => 'زمرے کا بجٹ شامل کریں';

  @override
  String budgetsSpentOf(String spent, String limit) {
    return '$limit میں سے $spent';
  }

  @override
  String budgetsLeft(String amount) {
    return '$amount باقی';
  }

  @override
  String budgetsNear(int percent, String amount) {
    return '$percent% استعمال، $amount باقی';
  }

  @override
  String budgetsOver(String amount) {
    return '$amount زیادہ خرچ';
  }

  @override
  String budgetsCardSemantics(String name, String spent, String limit, String status) {
    return '$name، $limit میں سے $spent، $status';
  }

  @override
  String get budgetsAmountLabel => 'ہر مہینے کا بجٹ';

  @override
  String get budgetsAmountHelp =>
      'جب تک آپ تبدیل نہ کریں ہر مہینے یہی رہے گا۔ پچھلے مہینے ویسے ہی رہیں گے۔';

  @override
  String get budgetsSave => 'بجٹ محفوظ کریں';

  @override
  String get budgetsRemove => 'بجٹ ہٹائیں';

  @override
  String get budgetsSaved => 'بجٹ محفوظ ہو گیا';

  @override
  String get budgetsRemoved => 'بجٹ ہٹا دیا گیا';

  @override
  String budgetNearMessage(String name, int percent) {
    return '$name: اس مہینے کے بجٹ کا $percent% استعمال ہو گیا';
  }

  @override
  String budgetOverMessage(String name, String amount) {
    return '$name: اس مہینے کے بجٹ سے $amount زیادہ';
  }

  @override
  String get homeMoneyIn => 'آمدنی';

  @override
  String get homeMoneyOut => 'خرچ';

  @override
  String get homeBudgetNone => 'اس مہینے کا ابھی کوئی بجٹ نہیں';

  @override
  String homeBudgetAlerts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count زمرے اپنے بجٹ کے قریب یا اس سے زیادہ ہیں',
      one: '1 زمرہ اپنے بجٹ کے قریب یا اس سے زیادہ ہے',
    );
    return '$_temp0';
  }

  @override
  String get homeRecent => 'حالیہ';

  @override
  String get homeSeeAll => 'سب دیکھیں';

  @override
  String get homeOpenAccounts => 'اکاؤنٹس کھولیں';

  @override
  String get homeMenuInsights => 'تجزیہ';

  @override
  String get insightsTitle => 'تجزیہ';

  @override
  String insightsSpan(String span) {
    String _temp0 = intl.Intl.selectLogic(span, {
      'week': 'ہفتہ',
      'month': 'مہینہ',
      'quarter': 'سہ ماہی',
      'year': 'سال',
      'other': 'دورانیہ',
    });
    return '$_temp0';
  }

  @override
  String get insightsPrevious => 'پچھلا دورانیہ';

  @override
  String get insightsNext => 'اگلا دورانیہ';

  @override
  String get insightsEmpty => 'اس دورانیے میں کوئی خرچ نہیں';

  @override
  String get insightsSplitTitle => 'خرچ، بچت اور خیرات';

  @override
  String insightsPurpose(String purpose) {
    String _temp0 = intl.Intl.selectLogic(purpose, {
      'spend': 'خرچ',
      'save': 'بچت',
      'give': 'خیرات',
      'other': 'خرچ',
    });
    return '$_temp0';
  }

  @override
  String get insightsOther => 'دیگر';

  @override
  String get insightsTopPlaces => 'پیسہ زیادہ تر کہاں جاتا ہے';

  @override
  String get insightsByAmount => 'رقم کے لحاظ سے';

  @override
  String get insightsByCount => 'کتنی بار کے لحاظ سے';

  @override
  String insightsTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بار',
      one: '1 بار',
    );
    return '$_temp0';
  }

  @override
  String get insightsTrend => 'آمدنی اور خرچ';

  @override
  String insightsTrendSemantics(String label, String income, String expense) {
    return '$label: آمدنی $income، خرچ $expense';
  }

  @override
  String get insightsByMethod => 'ادائیگی کے طریقے کے لحاظ سے';

  @override
  String insightsRowSemantics(String name, String amount, int percent) {
    return '$name، $amount، $percent%';
  }

  @override
  String get homeMenuReminder => 'شام کی یاد دہانی';

  @override
  String get reminderTitle => 'شام کی یاد دہانی';

  @override
  String get reminderSwitch => 'آج کا خرچ لکھنے کی یاد دلائیں';

  @override
  String get reminderTime => 'وقت';

  @override
  String get reminderHelp =>
      'روزانہ اس وقت ایک اطلاع۔ اسے دبا کر فوری اندراج کھولیں۔ کچھ بھی کہیں نہیں بھیجا جاتا۔';

  @override
  String get reminderPermissionDenied =>
      'Home Ledger کی اطلاعات بند ہیں۔ فون کی سیٹنگز میں انہیں آن کریں۔';

  @override
  String get nudgeTitle => 'آج کوئی نقد خرچ ہوا؟';

  @override
  String get nudgeBody => 'چند سیکنڈ میں لکھ لیں۔';

  @override
  String get nudgeChannel => 'شام کی یاد دہانی';

  @override
  String get shortcutAddExpense => 'نقد خرچ لکھیں';

  @override
  String get shortcutAddEidi => 'عیدی لکھیں';

  @override
  String get homeMenuBackup => 'ایکسپورٹ اور بیک اپ';

  @override
  String get backupTitle => 'ایکسپورٹ اور بیک اپ';

  @override
  String get exportHeading => 'اندراجات ایکسپورٹ کریں (CSV)';

  @override
  String get exportHelp =>
      'Excel یا Google Sheets میں کھلتی ہے۔ آپ خود طے کرتے ہیں کہ کہاں بھیجنی ہے۔';

  @override
  String exportPeriod(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'thisMonth': 'اس مہینے',
      'lastMonth': 'پچھلے مہینے',
      'thisYear': 'اس سال',
      'all': 'سب کچھ',
      'other': 'سب کچھ',
    });
    return '$_temp0';
  }

  @override
  String get exportButton => 'ایکسپورٹ کریں';

  @override
  String get exportNothing => 'اس دورانیے میں کوئی اندراج نہیں';

  @override
  String get csvHeader =>
      'تاریخ|قسم|رقم|کرنسی|اکاؤنٹ|کس اکاؤنٹ میں|زمرہ|ادائیگی کا طریقہ|مقصد|نوٹ|کون یا کہاں|ٹیگز';

  @override
  String get backupHeading => 'بیک اپ';

  @override
  String get backupHelp =>
      'اس فون کا سارا ڈیٹا ایک فائل میں محفوظ ہوتا ہے۔ اسے کسی محفوظ جگہ رکھیں، جیسے Google Drive۔ یہ خفیہ کاری شدہ نہیں، اس لیے کسی اور کو نہ دیں۔';

  @override
  String get backupButton => 'ابھی بیک اپ بنائیں';

  @override
  String get backupFailed => 'بیک اپ نہیں بن سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get restoreButton => 'بیک اپ سے بحال کریں';

  @override
  String get restoreConfirmTitle => 'یہ بیک اپ بحال کریں؟';

  @override
  String get restoreConfirmBody =>
      'بیک اپ کے اندراجات واپس شامل ہو جائیں گے۔ اس فون سے کچھ حذف نہیں ہوگا، اور بعد میں کیے گئے اندراجات رہیں گے۔';

  @override
  String get restoreConfirm => 'بحال کریں';

  @override
  String restoreDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بیک اپ بحال ہو گیا: $count اندراج شامل یا تازہ ہوئے۔',
      one: 'بیک اپ بحال ہو گیا: 1 اندراج شامل یا تازہ ہوا۔',
      zero: 'بیک اپ بحال ہو گیا۔ شامل کرنے کو کچھ نیا نہیں۔',
    );
    return '$_temp0';
  }

  @override
  String get restoreErrorNotBackup => 'یہ فائل Home Ledger کا بیک اپ نہیں ہے۔';

  @override
  String get restoreErrorNewer =>
      'یہ بیک اپ ایپ کے نئے ورژن کا ہے۔ ایپ اپ ڈیٹ کریں، پھر دوبارہ کوشش کریں۔';

  @override
  String get restoreErrorOtherAccount => 'یہ بیک اپ کسی اور اکاؤنٹ کا ہے۔';
}
