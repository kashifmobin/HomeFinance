import 'package:material_ui/material_ui.dart';

/// Categorical series colours for charts (dataviz reference palette, slots 1–3), selected per
/// mode, not flipped. Validated with the dataviz skill's validate_palette.js against our
/// surfaces (#FFFFFF light, #1E1E1C dark), all pairs: CVD ΔE >= 12.6 light / 12.8 dark,
/// normal-vision ΔE >= 23.0 / 19.4. In light mode slots 2–3 are below 3:1 on the surface, so
/// every chart prints its figures beside the marks (relief rule); colour is never the only cue.
///
/// Fixed order, never cycled: series 1 = income / spent, 2 = expense / saved, 3 = given.
@immutable
class ChartColors {
  const ChartColors._(this.series);

  static const _light = ChartColors._([Color(0xFF257DE0), Color(0xFFF47230), Color(0xFF00B894)]);
  static const _dark = ChartColors._([Color(0xFF338CED), Color(0xFFE76624), Color(0xFF00A888)]);

  final List<Color> series;

  static ChartColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;
}
