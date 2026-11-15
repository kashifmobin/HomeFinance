import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  List<TextStyle> styles(ThemeData t) => [
    t.textTheme.displayLarge!,
    t.textTheme.headlineLarge!,
    t.textTheme.headlineMedium!,
    t.textTheme.titleLarge!,
    t.textTheme.bodyLarge!,
    t.textTheme.bodyMedium!,
    t.textTheme.labelLarge!,
    t.textTheme.labelSmall!,
    t.appBarTheme.titleTextStyle!,
  ];

  for (final brightness in Brightness.values) {
    test('Urdu theme ($brightness): Urdu font, no letter-spacing, natural line height', () {
      for (final s in styles(AppTheme.build(brightness, urdu: true))) {
        expect(s.fontFamily, 'NotoNaskhArabic');
        expect(s.fontFamilyFallback, ['Inter']);
        expect(s.letterSpacing ?? 0, 0, reason: 'letter-spacing breaks Arabic-script joining');
        expect(s.height, isNull, reason: 'fixed Latin line heights clip Naskh marks');
      }
    });

    test('English theme ($brightness): Inter, with the Urdu font as fallback', () {
      for (final s in styles(AppTheme.build(brightness))) {
        expect(s.fontFamily, 'Inter');
        expect(s.fontFamilyFallback, ['NotoNaskhArabic']);
      }
    });
  }

  test('Urdu keeps the same sizes, weights and colours as English', () {
    final en = AppTheme.light();
    final ur = AppTheme.light(urdu: true);
    expect(ur.colorScheme, en.colorScheme);
    for (final (a, b) in [
      (en.textTheme.bodyLarge!, ur.textTheme.bodyLarge!),
      (en.textTheme.headlineMedium!, ur.textTheme.headlineMedium!),
    ]) {
      expect(b.fontSize, a.fontSize);
      expect(b.fontWeight, a.fontWeight);
      expect(b.color, a.color);
    }
  });
}
