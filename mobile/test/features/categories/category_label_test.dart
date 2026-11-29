import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/seed/system_categories.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/categories/presentation/category_label.dart';
import 'package:home_ledger/l10n/app_localizations.dart';

CategoryRow row({String? key, String name = 'Stored name'}) => CategoryRow(
  id: 'c-1',
  systemKey: key,
  name: name,
  kind: CategoryKind.expense,
  purpose: PurposeType.spend,
  isSystem: key != null,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
  version: 1,
);

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ur = lookupAppLocalizations(const Locale('ur'));

  test('every default category has an English and an Urdu name', () {
    for (final c in systemCategories) {
      final english = en.categorySystemName(c.key);
      final urdu = ur.categorySystemName(c.key);
      expect(english, c.name, reason: c.key);
      expect(urdu, isNotEmpty, reason: c.key);
      expect(urdu, isNot(english), reason: '${c.key} is not translated');
    }
  });

  test('default categories show the current language', () {
    expect(categoryLabel(en, row(key: 'rent')), 'Rent');
    expect(categoryLabel(ur, row(key: 'rent')), 'کرایہ');
  });

  test('own categories and unknown keys show the stored name', () {
    expect(categoryLabel(ur, row(name: 'Chai')), 'Chai');
    expect(categoryLabel(ur, row(key: 'from_a_newer_version', name: 'New one')), 'New one');
  });
}
