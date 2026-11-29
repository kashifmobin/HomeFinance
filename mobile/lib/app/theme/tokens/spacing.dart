/// Spacing, radius and size tokens from prototype/theme/tokens.json (8 px rhythm, 4 px half-step).
abstract final class AppSpace {
  /// Icon-to-label gap, tight inline spacing.
  static const double s1 = 4;

  /// Gap between related items.
  static const double s2 = 8;

  /// Card padding on mobile, default stack gap.
  static const double s4 = 16;

  /// Card padding on tablet, gap between cards.
  static const double s6 = 24;

  /// Gap between page sections on mobile.
  static const double s10 = 40;

  /// Gap between page sections on tablet.
  static const double s16 = 64;

  /// Side page padding below 768 dp.
  static const double gutterMobile = 16;

  /// Side page padding from 768 dp.
  static const double gutterTablet = 24;

  static const double bpTablet = 768;
}

abstract final class AppRadius {
  /// Checkboxes, tags, small badges.
  static const double sm = 4;

  /// Buttons, inputs, menus.
  static const double md = 8;

  /// Cards, sheets, dialogs.
  static const double lg = 16;
}

abstract final class AppSize {
  /// Minimum tap target (CLAUDE.md: 48 dp).
  static const double minTapTarget = 48;
}
