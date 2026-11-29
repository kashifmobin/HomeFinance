import 'package:material_ui/material_ui.dart';

/// "Minimal Light" colour tokens, ported from prototype/theme/tokens.json.
///
/// The prototype only defines a light palette. The dark palette is derived here
/// (same roles, same contrast targets: ink >= 7:1, ink-muted >= 4.5:1,
/// on-accent on accent >= 4.5:1) and is checked by test/app/theme/contrast_test.dart.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.surfaceSunken,
    required this.border,
    required this.borderControl,
    required this.ink,
    required this.inkMuted,
    required this.accent,
    required this.accentSoft,
    required this.onAccent,
    required this.scrim,
    required this.success,
    required this.danger,
  });

  /// Page background on every screen size.
  final Color bg;

  /// Cards, sheets, inputs, navigation bars.
  final Color surface;

  /// Recessed areas: table headers, sidebars.
  final Color surfaceSunken;

  /// Hairline dividers and card outlines (decorative only).
  final Color border;

  /// Input, checkbox and select edges (3:1 or better on surface).
  final Color borderControl;

  /// Primary text and icons.
  final Color ink;

  /// Secondary text, labels, captions.
  final Color inkMuted;

  /// The one brand colour: primary buttons, links, focus, selection.
  final Color accent;

  /// Tinted backgrounds for selected rows, tags, info notes.
  final Color accentSoft;

  /// Text and icons on accent and danger.
  final Color onAccent;

  /// Overlay behind dialogs and bottom sheets.
  final Color scrim;

  /// Success state only, never decorative.
  final Color success;

  /// Errors, destructive actions, invalid inputs.
  final Color danger;

  static const AppColors light = AppColors(
    bg: Color(0xFFFAFAF9),
    surface: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF3F3F1),
    border: Color(0xFFE7E5E1),
    borderControl: Color(0xFF8A8882),
    ink: Color(0xFF1C1C1A),
    inkMuted: Color(0xFF5F5E5A),
    accent: Color(0xFF2B5AA8),
    accentSoft: Color(0xFFE8EEF8),
    onAccent: Color(0xFFFFFFFF),
    scrim: Color(0x661C1C1A), // ink at 40%
    success: Color(0xFF1E7A46),
    danger: Color(0xFFB42318),
  );

  static const AppColors dark = AppColors(
    bg: Color(0xFF151514),
    surface: Color(0xFF1E1E1C),
    surfaceSunken: Color(0xFF111110),
    border: Color(0xFF34332F),
    borderControl: Color(0xFF8F8D86),
    ink: Color(0xFFEDECE8),
    inkMuted: Color(0xFFADABA5),
    accent: Color(0xFF8FB0E8),
    accentSoft: Color(0xFF233552),
    onAccent: Color(0xFF10213D),
    scrim: Color(0x99000000),
    success: Color(0xFF6CC48F),
    danger: Color(0xFFF08A7E),
  );

  /// The tokens for the current theme.
  static AppColors of(BuildContext context) => Theme.of(context).extension<AppColors>() ?? light;

  List<Color> get _all => [
    bg, surface, surfaceSunken, border, borderControl, ink, inkMuted, //
    accent, accentSoft, onAccent, scrim, success, danger,
  ];

  static AppColors _fromList(List<Color> v) => AppColors(
    bg: v[0],
    surface: v[1],
    surfaceSunken: v[2],
    border: v[3],
    borderControl: v[4],
    ink: v[5],
    inkMuted: v[6],
    accent: v[7],
    accentSoft: v[8],
    onAccent: v[9],
    scrim: v[10],
    success: v[11],
    danger: v[12],
  );

  @override
  AppColors copyWith({Color? accent, Color? accentSoft}) {
    final v = _all;
    if (accent != null) v[7] = accent;
    if (accentSoft != null) v[8] = accentSoft;
    return _fromList(v);
  }

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    final a = _all;
    final b = other._all;
    return _fromList([for (var i = 0; i < a.length; i++) Color.lerp(a[i], b[i], t)!]);
  }
}
