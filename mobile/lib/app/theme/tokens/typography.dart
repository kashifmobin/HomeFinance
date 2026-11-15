import 'package:material_ui/material_ui.dart';

/// Type scale from prototype/theme/tokens.json. Sizes are logical pixels and scale with the
/// user's text-size setting (never fixed).
abstract final class AppType {
  static const String fontFamily = 'Inter';

  /// Urdu UI font (bundled). Naskh rather than Nastaliq: legible at 12-16 sp and fits
  /// fixed-height controls without clipping (LOC-03).
  static const String urduFontFamily = 'NotoNaskhArabic';

  /// The same scale for Urdu: same size and weight, but no letter-spacing (it breaks Arabic-script
  /// joining) and the font's own line height (fixed Latin line heights clip Naskh marks).
  static TextStyle urdu(TextStyle style) =>
      TextStyle(fontSize: style.fontSize, fontWeight: style.fontWeight);

  /// Hero titles on tablet; use [h1] on phones.
  static const TextStyle display = TextStyle(
    fontSize: 40,
    height: 44 / 40,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.8, // -0.02em
  );

  /// Page titles.
  static const TextStyle h1 = TextStyle(
    fontSize: 32,
    height: 38 / 32,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.48,
  );

  /// Section titles.
  static const TextStyle h2 = TextStyle(
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.24,
  );

  /// Card and dialog titles.
  static const TextStyle h3 = TextStyle(fontSize: 18, height: 26 / 18, fontWeight: FontWeight.w600);

  /// Default reading text; never below 16 on inputs.
  static const TextStyle body = TextStyle(
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
  );

  /// Helper text and secondary metadata.
  static const TextStyle small = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
  );

  /// Buttons, form labels, navigation items.
  static const TextStyle label = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
  );

  /// Timestamps, overlines, badges (use in ink-muted).
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.24,
  );
}
