import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/db/db_providers.dart';
import '../core/db/tables/app_settings.dart';
import '../features/app_lock/presentation/app_lock_gate.dart';
import '../l10n/app_localizations.dart';
import 'config/app_config.dart';
import 'launch_action_handler.dart';
import 'router.dart';
import 'theme/app_theme.dart';
import 'theme/tokens/colors.dart';

/// Root widget: theme and language from this install's settings (local DB), routing.
class HomeLedgerApp extends ConsumerWidget {
  const HomeLedgerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final settings = ref.watch(appSettingsProvider);

    // The settings row is local and arrives within a frame; show a plain background until then
    // so the first screen never flashes in the wrong language.
    final row = settings.value;
    if (row == null) {
      final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
      return ColoredBox(color: dark ? AppColors.dark.bg : AppColors.light.bg);
    }

    final saved = row.locale;
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: config.isDev,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (row.themeMode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      },
      // Saved choice, or the phone's language until one is chosen.
      locale: saved == null ? null : Locale(saved),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Urdu gets its own type (font, line height, no letter-spacing) on the same colours.
      // The app lock covers everything below it, in the same theme and language.
      builder: (context, child) {
        final gated = AppLockGate(child: LaunchActionHandler(child: child!));
        if (Localizations.localeOf(context).languageCode != 'ur') return gated;
        final brightness = Theme.of(context).brightness;
        return Theme(data: AppTheme.build(brightness, urdu: true), child: gated);
      },
      routerConfig: ref.watch(routerProvider),
    );
  }
}
