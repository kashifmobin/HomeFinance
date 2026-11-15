import 'package:material_ui/material_ui.dart';

import 'tokens/colors.dart';
import 'tokens/spacing.dart';
import 'tokens/typography.dart';

/// Builds Material themes from the Minimal Light tokens. Widgets read tokens through
/// `Theme.of(context).extension<AppColors>()` or the standard ColorScheme roles.
///
/// [urdu] switches the type to the Urdu font (see [AppType.urdu]); colours and spacing are shared.
abstract final class AppTheme {
  static ThemeData light({bool urdu = false}) => build(Brightness.light, urdu: urdu);
  static ThemeData dark({bool urdu = false}) => build(Brightness.dark, urdu: urdu);

  static ThemeData build(Brightness brightness, {bool urdu = false}) =>
      _build(brightness == Brightness.dark ? AppColors.dark : AppColors.light, brightness, urdu);

  static ThemeData _build(AppColors c, Brightness brightness, bool urdu) {
    TextStyle t(TextStyle s) => urdu ? AppType.urdu(s) : s;
    final family = urdu ? AppType.urduFontFamily : AppType.fontFamily;
    // Each font covers the other's script when a screen mixes them (e.g. "اردو" on an English screen).
    final fallback = [urdu ? AppType.fontFamily : AppType.urduFontFamily];

    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      primaryContainer: c.accentSoft,
      onPrimaryContainer: c.ink,
      secondary: c.accent,
      onSecondary: c.onAccent,
      error: c.danger,
      onError: c.onAccent,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.inkMuted,
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: c.bg,
      surfaceContainer: c.surfaceSunken,
      outline: c.borderControl,
      outlineVariant: c.border,
      scrim: c.scrim,
    );

    final textTheme =
        TextTheme(
          displayLarge: t(AppType.display),
          headlineLarge: t(AppType.h1),
          headlineMedium: t(AppType.h2),
          titleLarge: t(AppType.h3),
          bodyLarge: t(AppType.body),
          bodyMedium: t(AppType.small),
          labelLarge: t(AppType.label),
          labelSmall: t(AppType.caption),
        ).apply(
          bodyColor: c.ink,
          displayColor: c.ink,
          fontFamily: family,
          fontFamilyFallback: fallback,
        );
    final label = t(AppType.label).copyWith(fontFamily: family, fontFamilyFallback: fallback);

    final controlShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md));
    const minButton = Size(AppSize.minTapTarget, AppSize.minTapTarget);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: family,
      fontFamilyFallback: fallback,
      textTheme: textTheme,
      scaffoldBackgroundColor: c.bg,
      extensions: [c],
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: t(AppType.h3)
            .copyWith(color: c.ink, fontFamily: family, fontFamilyFallback: fallback),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0, // borders before shadows
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: c.border),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: minButton,
          shape: controlShape,
          textStyle: label,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: minButton,
          shape: controlShape,
          side: BorderSide(color: c.borderControl),
          foregroundColor: c.ink,
          textStyle: label,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: minButton, shape: controlShape),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpace.s4,
          vertical: AppSpace.s2 + AppSpace.s1,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: c.borderControl),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: c.borderControl),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: c.accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: c.danger),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        modalBarrierColor: c.scrim,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        barrierColor: c.scrim,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.accentSoft,
      ),
    );
  }
}
