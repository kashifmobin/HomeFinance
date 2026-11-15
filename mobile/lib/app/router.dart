import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/db/db_providers.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/settings/presentation/language_screen.dart';

abstract final class AppRoutes {
  /// First run: pick a language before anything else (UX_FLOWS.md onboarding step 1).
  static const welcome = '/welcome';
  static const home = '/';

  /// Change language later (opened from Home until Settings exists).
  static const language = '/language';
}

/// App routes. Auth, the rest of onboarding and the family-invite deep link come in later slices.
final routerProvider = Provider<GoRouter>((ref) {
  // Re-run redirects when settings change, without rebuilding the router.
  final refresh = ValueNotifier<int>(0);
  ref.listen(appSettingsProvider, (_, _) => refresh.value++);

  bool needsLanguage() {
    final row = ref.read(appSettingsProvider).value;
    return row != null && row.locale == null && row.onboardingCompletedAt == null;
  }

  final router = GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: refresh,
    redirect: (context, state) {
      final atWelcome = state.matchedLocation == AppRoutes.welcome;
      if (needsLanguage()) return atWelcome ? null : AppRoutes.welcome;
      return atWelcome ? AppRoutes.home : null;
    },
    routes: [
      GoRoute(path: AppRoutes.home, builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const LanguageScreen(firstRun: true),
      ),
      GoRoute(
        path: AppRoutes.language,
        builder: (context, state) => const LanguageScreen(firstRun: false),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
