import 'package:meta/meta.dart';

import '../tables/ledger_enums.dart';

/// A default category. Ids and keys match `shared/system_categories.json` and the server seed;
/// a test fails if they drift apart. Never change an id or key once shipped.
@immutable
class SystemCategory {
  const SystemCategory(this.id, this.key, this.kind, this.name, {this.purpose = PurposeType.spend});

  final String id;
  final String key;
  final CategoryKind kind;
  final PurposeType purpose;

  /// English fallback; the UI shows the localized name for [key].
  final String name;
}

const _p = '00000000-0000-4000-8000-000000000';

/// FEATURES.md "Default categories".
const List<SystemCategory> systemCategories = [
  SystemCategory('${_p}101', 'food_groceries', CategoryKind.expense, 'Food & groceries'),
  SystemCategory('${_p}102', 'eating_out', CategoryKind.expense, 'Eating out'),
  SystemCategory('${_p}103', 'transport_fuel', CategoryKind.expense, 'Transport & fuel'),
  SystemCategory('${_p}104', 'utilities', CategoryKind.expense, 'Utilities'),
  SystemCategory('${_p}105', 'rent', CategoryKind.expense, 'Rent'),
  SystemCategory('${_p}106', 'education', CategoryKind.expense, 'Education'),
  SystemCategory('${_p}107', 'health', CategoryKind.expense, 'Health'),
  SystemCategory('${_p}108', 'home_maintenance', CategoryKind.expense, 'Home maintenance'),
  SystemCategory('${_p}109', 'clothing', CategoryKind.expense, 'Clothing'),
  SystemCategory('${_p}110', 'entertainment', CategoryKind.expense, 'Entertainment'),
  SystemCategory('${_p}111', 'family_gifts', CategoryKind.expense, 'Family & gifts'),
  SystemCategory(
    '${_p}112',
    'charity',
    CategoryKind.expense,
    'Charity, Sadaqah & Zakat',
    purpose: PurposeType.give,
  ),
  SystemCategory('${_p}113', 'savings', CategoryKind.expense, 'Savings', purpose: PurposeType.save),
  SystemCategory('${_p}114', 'debt_repayment', CategoryKind.expense, 'Debt repayment'),
  SystemCategory('${_p}115', 'other_expense', CategoryKind.expense, 'Other'),
  SystemCategory('${_p}201', 'salary', CategoryKind.income, 'Salary'),
  SystemCategory('${_p}202', 'business', CategoryKind.income, 'Business'),
  SystemCategory('${_p}203', 'pocket_money', CategoryKind.income, 'Pocket money'),
  SystemCategory('${_p}204', 'gift_eidi', CategoryKind.income, 'Gift / Eidi'),
  SystemCategory('${_p}205', 'refund', CategoryKind.income, 'Refund'),
  SystemCategory('${_p}206', 'loan_received', CategoryKind.income, 'Loan received'),
  SystemCategory('${_p}207', 'other_income', CategoryKind.income, 'Other'),
];
