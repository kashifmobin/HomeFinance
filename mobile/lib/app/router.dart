import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/db/app_database.dart';
import '../core/db/db_providers.dart';
import '../features/accounts/presentation/account_form_screen.dart';
import '../features/accounts/presentation/accounts_screen.dart';
import '../features/app_lock/presentation/app_lock_settings_screen.dart';
import '../features/auth/presentation/code_screen.dart';
import '../features/auth/presentation/sign_in_screen.dart';
import '../features/backup/presentation/backup_screen.dart';
import '../features/budgets/presentation/budgets_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/insights/presentation/insights_screen.dart';
import '../features/settings/presentation/language_screen.dart';
import '../features/settings/presentation/reminder_screen.dart';
import '../features/transactions/domain/entry_draft.dart';
import '../features/transactions/presentation/activity_screen.dart';
import '../features/transactions/presentation/entry_screen.dart';
import '../features/transactions/presentation/quick_add_screen.dart';

abstract final class AppRoutes {
  /// First run: pick a language before anything else (UX_FLOWS.md onboarding step 1).
  static const welcome = '/welcome';
  static const signIn = '/sign-in';

  /// Enter the emailed code. The email address is passed as `extra`.
  static const signInCode = '/sign-in/code';
  static const home = '/';

  /// Change language later (from Home or Sign in, until Settings exists).
  static const language = '/language';

  /// Turn the app lock on or off (from Home, until Settings exists).
  static const appLock = '/app-lock';

  /// Accounts with live balances (from Home until the dashboard arrives).
  static const accounts = '/accounts';
  static const accountNew = '/accounts/new';
  static String accountEdit(String id) => '/accounts/$id';

  /// Add an expense or income (quick add replaces this entry point in slice 7).
  static const entryNew = '/entry/new';

  /// Quick add (FAST-01): keypad first, last-used choices. The main way to add an entry.
  static const quickAdd = '/quick-add';
  static const quickAddIncome = '/quick-add?type=income';

  /// Evening reminder settings (FAST-06).
  static const reminder = '/reminder';

  /// CSV export and local backup / restore.
  static const backup = '/backup';
  static String entryEdit(String id) => '/entry/$id';

  /// Entries list (from Home until the bottom bar arrives).
  static const activity = '/activity';

  /// Monthly budgets (from Home until the dashboard arrives).
  static const budgets = '/budgets';

  /// Charts and reports (from Home until the bottom bar arrives).
  static const insights = '/insights';
}

/// Where the app should be for these settings, or null to stay at [location].
/// First launch → language; signed out → sign in; signed in → never the sign-in screens.
/// "Signed in" is local (`current_profile_id`), so a signed-in user opens the app offline.
@visibleForTesting
String? redirectFor(AppSettingsRow? row, String location) {
  if (row == null) return null;
  final atWelcome = location == AppRoutes.welcome;
  final atSignIn = location.startsWith(AppRoutes.signIn);

  if (row.locale == null && row.onboardingCompletedAt == null) {
    return atWelcome ? null : AppRoutes.welcome;
  }
  final signedIn = row.currentProfileId != null;
  if (!signedIn) {
    return (atSignIn || location == AppRoutes.language) ? null : AppRoutes.signIn;
  }
  return (atWelcome || atSignIn) ? AppRoutes.home : null;
}

/// App routes. The rest of onboarding and the family-invite deep link come in later slices.
final routerProvider = Provider<GoRouter>((ref) {
  // Re-run redirects when settings change, without rebuilding the router.
  final refresh = ValueNotifier<int>(0);
  ref.listen(appSettingsProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: refresh,
    redirect: (context, state) =>
        redirectFor(ref.read(appSettingsProvider).value, state.matchedLocation),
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
      GoRoute(path: AppRoutes.appLock, builder: (context, state) => const AppLockSettingsScreen()),
      GoRoute(
        path: AppRoutes.entryNew,
        builder: (context, state) => EntryScreen(prefill: state.extra as EntryPrefill?),
      ),
      GoRoute(
        path: AppRoutes.quickAdd,
        builder: (context, state) => QuickAddScreen(
          initialType: state.uri.queryParameters['type'] == 'income'
              ? EntryType.income
              : EntryType.expense,
        ),
      ),
      GoRoute(path: AppRoutes.reminder, builder: (context, state) => const ReminderScreen()),
      GoRoute(path: AppRoutes.backup, builder: (context, state) => const BackupScreen()),
      GoRoute(
        path: '/entry/:id',
        builder: (context, state) => EntryScreen(transactionId: state.pathParameters['id']),
      ),
      GoRoute(path: AppRoutes.activity, builder: (context, state) => const ActivityScreen()),
      GoRoute(path: AppRoutes.budgets, builder: (context, state) => const BudgetsScreen()),
      GoRoute(path: AppRoutes.insights, builder: (context, state) => const InsightsScreen()),
      GoRoute(
        path: AppRoutes.accounts,
        builder: (context, state) => const AccountsScreen(),
        routes: [
          GoRoute(path: 'new', builder: (context, state) => const AccountFormScreen()),
          GoRoute(
            path: ':id',
            builder: (context, state) => AccountFormScreen(accountId: state.pathParameters['id']),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) => const SignInScreen(),
        routes: [
          GoRoute(
            path: 'code',
            redirect: (context, state) => state.extra is String ? null : AppRoutes.signIn,
            builder: (context, state) => CodeScreen(email: state.extra! as String),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
