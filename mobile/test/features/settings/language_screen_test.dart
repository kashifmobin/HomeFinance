import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/features/settings/presentation/language_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

const _urduHomeEmpty = 'ابھی کوئی اندراج نہیں';

void main() {
  group('first launch', () {
    testWidgets('opens on the language screen with the title in both languages', (tester) async {
      await pumpApp(tester);

      expect(find.byType(LanguageScreen), findsOneWidget);
      expect(find.text('Choose your language'), findsOneWidget);
      expect(find.text('اپنی زبان منتخب کریں'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('اردو'), findsOneWidget);
      // Each title line is laid out in its own direction.
      expect(
        Directionality.of(tester.element(find.text('اپنی زبان منتخب کریں'))),
        TextDirection.rtl,
      );
      expect(
        Directionality.of(tester.element(find.text('Choose your language'))),
        TextDirection.ltr,
      );
    });

    testWidgets('one tap on اردو saves Urdu and opens Home right to left', (tester) async {
      final db = await pumpApp(tester);

      await tester.tap(find.text('اردو'));
      await settle(tester);

      expect((await db.settingsDao.get()).locale, 'ur');
      expect(find.byType(LanguageScreen), findsNothing);
      expect(find.text(_urduHomeEmpty), findsOneWidget);
      expect(Directionality.of(tester.element(find.text(_urduHomeEmpty))), TextDirection.rtl);
      expect(
        Theme.of(tester.element(find.text(_urduHomeEmpty))).textTheme.titleLarge?.fontFamily,
        'NotoNaskhArabic',
      );
    });

    testWidgets('one tap on English saves English and opens Home left to right', (tester) async {
      final db = await pumpApp(tester);

      await tester.tap(find.text('English'));
      await settle(tester);

      expect((await db.settingsDao.get()).locale, 'en');
      expect(find.text('No entries yet'), findsOneWidget);
      expect(Directionality.of(tester.element(find.text('No entries yet'))), TextDirection.ltr);
    });

    testWidgets('works with large text (200%) without overflow', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('meets tap-target, labelling and contrast guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });

  group('changing language later', () {
    testWidgets('a saved choice skips the language screen', (tester) async {
      await pumpApp(tester, savedLocale: 'ur');
      expect(find.byType(LanguageScreen), findsNothing);
      expect(find.text(_urduHomeEmpty), findsOneWidget);
    });

    testWidgets('Home → Language marks the current one; picking Urdu goes back to Home in Urdu', (
      tester,
    ) async {
      await pumpApp(tester, savedLocale: 'en');

      await tester.tap(find.byTooltip('Language'));
      await settle(tester);
      expect(find.byType(LanguageScreen), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('English')),
        isSemantics(isButton: true, isSelected: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('اردو')),
        isSemantics(isButton: true, isSelected: false),
      );

      await tester.tap(find.text('اردو'));
      await settle(tester);

      expect(find.byType(LanguageScreen), findsNothing);
      expect(find.text(_urduHomeEmpty), findsOneWidget);
    });

    testWidgets('language screen is right to left in Urdu and meets guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester, savedLocale: 'ur');
      await tester.tap(find.byTooltip('زبان'));
      await settle(tester);

      expect(Directionality.of(tester.element(find.text('English'))), TextDirection.rtl);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });
}
