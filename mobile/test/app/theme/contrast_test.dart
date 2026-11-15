import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/app/theme/tokens/colors.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG 2.x contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final (name, c) in [('light', AppColors.light), ('dark', AppColors.dark)]) {
    group('$name palette meets contrast targets', () {
      test('ink on bg/surface/sunken >= 7:1', () {
        for (final ground in [c.bg, c.surface, c.surfaceSunken]) {
          expect(contrast(c.ink, ground), greaterThanOrEqualTo(7));
        }
      });

      test('ink-muted on bg/surface >= 4.5:1', () {
        expect(contrast(c.inkMuted, c.bg), greaterThanOrEqualTo(4.5));
        expect(contrast(c.inkMuted, c.surface), greaterThanOrEqualTo(4.5));
      });

      test('on-accent on accent and accent on accent-soft >= 4.5:1', () {
        expect(contrast(c.onAccent, c.accent), greaterThanOrEqualTo(4.5));
        expect(contrast(c.accent, c.accentSoft), greaterThanOrEqualTo(4.5));
      });

      test('control borders >= 3:1 on surface', () {
        expect(contrast(c.borderControl, c.surface), greaterThanOrEqualTo(3));
      });

      test('success and danger text >= 4.5:1 on surface', () {
        expect(contrast(c.success, c.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(c.danger, c.surface), greaterThanOrEqualTo(4.5));
      });
    });
  }

  test('theme extension lerps between palettes', () {
    final mid = AppColors.light.lerp(AppColors.dark, 0.5);
    expect(mid.ink, isNot(AppColors.light.ink));
    expect(AppColors.light.lerp(AppColors.dark, 0).ink, AppColors.light.ink);
  });
}
