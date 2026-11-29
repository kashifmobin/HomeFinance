# Architecture

## Stack

| Layer | Choice | Why |
| --- | --- | --- |
| App | **Flutter** (Dart), Android and iPhone from day one | One codebase for both phones, good offline support |
| State | **Riverpod** | Testable, scalable |
| Navigation | **go_router** | Declarative, deep links (invite links) |
| Local DB | **Drift** (SQLite) | Typed SQL, migrations, reactive streams; mirrors server schema |
| Backend | **Node.js + Express (TypeScript)** REST API, modular monolith | Full control over auth, authorization and audit for financial data; see BACKEND.md |
| Database | **PostgreSQL** (managed) | Transactions, constraints, relational integrity |
| Sync | Push/pull sync endpoints on our API, cursor by server sequence (see BACKEND.md) | Offline-first |
| Notifications | `flutter_local_notifications` (reminders, work offline); FCM (Android) and APNs via FCM (iPhone) for family push sent by the backend | Reminders never need the network |
| Charts | `fl_chart` | Donut, bar, line |
| Message text parser | Pure Dart, on-device | Parses text the user pastes or shares; no OS message access |
| Secure storage | `flutter_secure_storage`, `local_auth` | Tokens, PIN/biometric |
| Export | `pdf`, `csv`, `share_plus` | Reports |
| Crash/analytics | Sentry (+ privacy-respecting analytics) | Stability |

### Why SQL (not Mongo)
Financial data needs integrity and transactions: account balances, transfers touching two accounts, goal contributions, foreign keys, and reporting aggregates (GROUP BY). PostgreSQL gives constraints and transactions, and the API enforces family privacy on top. Mongo would push all of that into app code.

## Offline-first design

- The **local SQLite DB is the source of truth for the UI.** All reads and writes hit local DB; UI never waits for network.
- Every synced table has: `id` (UUID generated on device), `created_at`, `updated_at`, `deleted_at` (soft delete), `device_id`, `version`.
- A local **outbox** table records pending changes.
- **Push:** when online, send outbox rows in order (batched). Server upserts by `id`.
- **Pull:** ask the server for rows changed since the last cursor (`server_seq > cursor`), apply locally. Using a server-assigned sequence avoids client clock problems.
- **Conflict rule:** last-write-wins by `updated_at` per row for most tables. For balances, never sync a stored balance; **compute from transactions**, so conflicts can't corrupt totals.
- **Deletes:** soft delete (`deleted_at`) so deletions sync.
- Push notification (FCM) or short polling can trigger a pull so family changes appear quickly.

## Security & privacy

- Auth handled by our API (see BACKEND.md): phone/email OTP, Google and Apple sign-in, 15-minute access JWT, rotating refresh tokens stored in secure storage (Keychain / Keystore).
- In the app (`features/auth`, `core/api`): tokens live only in `flutter_secure_storage` (`TokenStore`), never in SQLite or logs. Two Dio instances: a public one (sign-in, refresh) and one with `AuthInterceptor`, which adds the bearer token to operations the contract marks secure, refreshes it 30 s before expiry, and retries once after a 401. `TokenRefresher` allows one refresh at a time and shares it between callers (a reused refresh token revokes the session server-side); a rejected refresh clears the tokens and `current_profile_id`, which sends the router to Sign in. Being signed in is decided locally (`app_settings.current_profile_id` set), so a signed-in user opens the app offline. Sign-out calls `/v1/auth/logout` when reachable and always clears the local session; local data stays on the phone.
- Google sign-in (`google_sign_in`) is shown only when the app is built with `--dart-define=GOOGLE_SERVER_CLIENT_ID=<web client id>` (setup/SETUP.md step 9).
- **Server-side authorization** on every API request enforces: a user sees own rows; family members see rows where `visibility = 'family'` and they belong to that family and their role permits. Rules live in one backend policy module with a permission-matrix test, never only in the app. PostgreSQL RLS can be added later as a second layer.
- The app requests **no SMS, notification-listener, contacts or call-log permissions**. Pasted/shared message text is parsed on-device and never uploaded.
- App lock (AUTH-02, `mobile/lib/features/app_lock`): optional, off by default, per device and never synced. A 4–6 digit PIN, stored only as a salted PBKDF2-SHA256 hash (10,000 rounds; the format carries its round count) in `flutter_secure_storage`, never in Drift. The biometric choice and the wrong-PIN count are stored the same way. Fingerprint unlock (`local_auth`, biometric only) can be turned on after a PIN is set; the PIN stays the fallback. The UI says "fingerprint" only: `local_auth` already asks Android for weak or strong biometrics, but many Android phones (e.g. Tecno, Samsung, Xiaomi) rate their camera face unlock as "convenience" class, which Android never offers to apps, so face can't be promised. On iPhone the same switch would use Face ID; its wording is decided with iPhone testing. Locks on cold start and after 60 s or more in the background. The lock screen is drawn over the app in `MaterialApp.builder` (`AppLockGate`), so the screen underneath keeps its state but is offstage (not painted, tapped or read by screen readers). After 5 wrong PINs the app waits 30 s, doubling with each further wrong PIN up to 15 min, and the wait survives restarts. "Forgot PIN" signs out; any sign-out (including a rejected refresh token) removes the lock. Android needs `FlutterFragmentActivity`, AppCompat launch/normal themes and `USE_BIOMETRIC`; iOS has `NSFaceIDUsageDescription` (Urdu `InfoPlist.strings` comes with iPhone testing).
- Hiding screens from the app switcher is a later option: Android's `FLAG_SECURE` has no direct iOS equivalent, so it needs its own design.
- Encrypted transport (TLS). Consider SQLCipher for local DB encryption (P1).
- Data export and deletion available (privacy requirement).
- Only store what is needed: no card numbers, no bank credentials, no passwords of other services. Store at most last 4 digits as a label.

## Money rules (apply everywhere)

- Amounts stored as **integer minor units** (paisa) in `BIGINT`. `Rs 1,250.50` = `125050`. Currency code (ISO 4217) stored per account.
- Never use float/double for money. Use a `Money` value class in Dart.
- Transfers are one record with `from_account` and `to_account`; they never count as income/expense.
- Balances are **derived** (opening + sum of movements). Optional cached balance for speed, rebuildable.
- All timestamps UTC in DB; display in user's timezone (Asia/Karachi default). Dates of transactions stored as `date` plus `occurred_at`.

## Repository layout (monorepo)

```
HomeFinance/
  CLAUDE.md, README.md, *.md   planning docs
  mobile/                      Flutter app
  backend/                     Node/Express + Prisma API (see BACKEND.md)
  shared/openapi.yaml          API contract
  prototype/                   old web prototype, reference only
```

### API contract
- `shared/openapi.yaml` describes every endpoint, request and response. **Change the contract first**, then the backend and the app.
- Backend: request/response zod schemas are checked against the contract in tests (or generated from it).
- App: the Dart API client is the package `mobile/packages/home_ledger_api/` (a path dependency), generated from the contract by `mobile/tool/gen_api.sh` (`openapi-generator` 7.17.0 pinned in `mobile/tool/openapitools.json`, `dart-dio` generator with `json_serializable`; `date` fields map to `String` `YYYY-MM-DD`). Never edited by hand; only its `pubspec.yaml` and `analysis_options.yaml` are kept by hand (listed in its `.openapi-generator-ignore`). The generator outputs a whole package, which is why it isn't under `lib/`.
- CI fails if the backend's routes and the contract disagree.

### CI per folder
- Changes under `mobile/` run format check, `flutter analyze`, `flutter test` and a debug APK build of the `dev` flavor; changes under `backend/` run lint, typecheck, tests and the Prisma migration check; changes to `shared/openapi.yaml` run both.

## Project structure (Flutter, feature-first, in `mobile/`)

```
mobile/
  pubspec.yaml
  packages/
    home_ledger_api/     # generated client from shared/openapi.yaml (do not edit)
  tool/gen_api.sh        # regenerates it
  lib/
    main.dart
    app/                 # router, theme, localization, DI
    core/
      api/               # Dio setup, auth interceptor, token refresh (hand-written)
      money/             # Money class, formatters
      db/                # Drift database, DAOs, migrations
      sync/              # outbox, pull/push, conflict
      notifications/
      text_parser/       # parsers for pasted/shared bank & wallet messages
      import/            # CSV/PDF statement parsers (on device)
      utils/
    features/
      auth/
      accounts/
      transactions/      # list, detail, quick add, parser
      fast_entry/        # one-line parser, favourites, paste/share prefill
      dashboard/
      insights/
      budgets/
      goals/             # personal + family
      bills/
      gifts/             # occasions, Eidi
      family/            # members, roles, invites, child profiles
      people_ledger/     # lend/borrow
      settings/
    l10n/                # app_en.arb, app_ur.arb
  test/
  integration_test/
```
Each feature: `data/` (repository, DAO), `domain/` (models, use cases), `presentation/` (screens, widgets, providers).

### App setup notes (Phase 0)
- **IDs:** Android `applicationId` and iOS bundle ID are `com.homeledger.app` (fixed: Google sign-in client IDs and store listings depend on it).
- **Flavors:** Android product flavors `dev` (`com.homeledger.app.dev`, "Home Ledger Dev"), `staging` (`.staging`) and `prod` (no suffix), so all three can be installed side by side. Run with `flutter run --flavor dev`. Dart reads the flavor via `appFlavor` in `lib/app/config/app_config.dart`; the API URL defaults per flavor and can be overridden with `--dart-define=API_BASE_URL=...`. Only `dev` allows plain HTTP, and only to `localhost`/`10.0.2.2` (`android/app/src/dev/res/xml/network_security_config.xml`). iOS schemes for the flavors need Xcode on a Mac and are added with iPhone testing.
- **Dev API from a phone on USB:** run `adb reverse tcp:3000 tcp:3000`, then the default `http://localhost:3000` reaches the API on this PC. Emulator: `--dart-define=API_BASE_URL=http://10.0.2.2:3000`.
- **Flutter 3.50 packages:** Material and Cupertino widgets come from `package:material_ui` and `package:cupertino_ui` (decoupled from the SDK); import those, not `package:flutter/material.dart`.
- **Theme:** "Minimal Light" tokens live in `lib/app/theme/tokens/` (colours, spacing/radius, type), ported from `prototype/theme/tokens.json`. The prototype has no dark palette, so the dark one is derived with the same roles and checked against WCAG contrast targets in `test/app/theme/contrast_test.dart`. Inter (Regular/Medium/SemiBold, SIL OFL) is bundled in `assets/fonts/inter/`; no runtime font downloads.
- **Money in Dart:** `lib/core/money/money.dart` (integer minor units, same 10^15 cap as the API, digit-by-digit parsing that also accepts Urdu digits, exact split/allocate, integer `percentOf` for budget thresholds) and `money_formatter.dart` (display only; wraps amounts in LTR isolates in Urdu).
- **Local database (Drift on SQLite):** `lib/core/db/` (`app_database.dart`, `tables/`, `daos/`, `db_providers.dart`). Drift is the typed Dart layer; SQLite is the database file on the phone. Tables arrive with the phase that needs them: Phase 0 has `profiles` (synced later) and `app_settings` (this install only: `install_id` sent as `deviceId` at sign-in, language, theme, onboarding, current profile). Phase 1 (schema v2) adds `accounts`, `categories` and `transactions` with `AccountsDao` (derived balances in one SQL query), `CategoriesDao` and `TransactionsDao`; enum columns store the server's values (e.g. `bank_transfer`). Default categories have fixed ids from `shared/system_categories.json` and are translated by `system_key` (`categoryLabel`, ARB `categorySystemName`). Budgets, goals and the rest come later; `outbox`/`sync_state` in Phase 3. Tokens never go in SQLite (secure storage). Timestamps are stored as ISO-8601 text (UTC).
- **Local migrations:** bump `schemaVersion`, add the step in `migration`, run `dart run drift_dev make-migrations` (writes `drift_schemas/app_database/drift_schema_vN.json` and, from v2, upgrade tests in `test/drift/`). `test/core/db/schema_test.dart` fails if a version has no snapshot or the created schema differs from the code. Codegen: `dart run build_runner build`; generated `*.g.dart` files are committed.
- **Accounts (Phase 1):** `lib/features/accounts/` (list with live balances and total, create/edit form; reached from the Home menu until the dashboard lands). The account kinds people pick are Cash, Bank, JazzCash, Easypaisa, Other wallet, Card and Gullak; JazzCash and Easypaisa are stored as `type = wallet` with a fixed `provider`. Once an account has transactions its opening balance and currency can't be edited (that would rewrite history); corrections go through reconciliation (ACC-03). Gullak accounts use an original drawn glyph (`GullakGlyph`), never a pig.
- **Entries (Phase 1):** `lib/features/transactions/` — the expense/income form (`/entry/new`, opened from the Home "Add entry" button until quick add and the bottom bar arrive). Only amount and account are required; category may stay empty ("Uncategorized"). The payment method follows the account kind (JazzCash account → JazzCash, bank → bank transfer) and the purpose follows the category (Charity → given, Savings → saved); both can be changed. Income always has purpose `spend`. The amount is in the account's currency (checked on save). A past date is stored at noon local time on that day so `occurred_on` never shifts. Save shows a snackbar whose Undo soft-deletes the new row. **Transfers** use the same form (Expense | Income | Transfer): one `transactions` row with `account_id` (from) and `to_account_id` (to), no category, purpose `spend`, method from the source account. Both accounts must be the profile's own, different, and in the same currency; cross-currency transfers are refused for now. **Activity** (`/activity`, from the Home menu) lists the latest 200 entries grouped by day; tapping one opens the same form in edit mode (`/entry/:id`), whose toolbar Delete soft-deletes with Undo. Edits bump `version` and keep `occurred_at` unless the day changes. The form also has "Who or where" (`counterparty`) and tags (comma-separated chips, stored in `transaction_tags`; Drift schema v3). **Search and filters (TXN-09):** a search field (note, who/where, tags, and category names as shown in the current language, resolved in the app since names are translated) and a filters sheet (type, date presets or range, accounts (either transfer leg), categories incl. uncategorized, methods, amount range on the size of the amount, exact tag). `TransactionQuery` + `TransactionsDao.watchSearch` build one SQL query over the profile's live rows (LIKE with escaped `%`/`_`, tag matches via `EXISTS`), newest first, capped at 200 with a note to narrow the search. A DAO test checks every query shape stays under 300 ms on 50k rows. **Quick add (FAST-01):** `/quick-add`, opened by every "Add entry" button. The app's own keypad (digits 0-9, `00`, `.`, backspace; always laid out left to right; pure logic in `AmountKeypad`, never `double`, capped at the currency's decimals and `Money.maxMinor`). Account, method and category start from the last entry of the same type (`TransactionsDao.lastEntered` by `created_at`) if still usable, else the first open account, its usual method and no category; no time-of-day guessing yet. Chips change account, category, date and add a note; Save is enabled once the amount is above zero. "More details" opens the full form with what was typed (`EntryPrefill`). A widget test checks "chai 150": open, 1-5-0, Save = 2 taps besides the digits; the 5 s target is checked from the tap count at 0.8 s per tap, because a stopwatch in a widget test times the harness, not a person (on-device timing: Phase 5 integration test). **Balance checks (ACC-03, FAST-12):** `AccountsRepository.reconcile` compares the real balance with the derived one in one database transaction: a difference becomes one signed `adjustment` row (history is never edited), and `accounts.reconciled_at` is set either way (Drift v5). The Accounts screen shows one "Is this still right?" card for the account checked longest ago once 7 days have passed since its last check (or creation); "Yes" records the check, "No, fix it" opens the balance sheet, also reachable from the account form. Adjustments show as "Balance adjustment" in Activity and only offer Delete (with Undo). **Same as yesterday:** a quick-add chip when yesterday has expenses; a sheet lists them all ticked, the person unticks any, and the rest are copied to today in one transaction with a single Undo. **Home (DASH-01):** with no account, "No entries yet" and one "Add account" action; otherwise `HomeDashboard`: total balance (tap for Accounts), this month money in / out (`TransactionsDao.watchPeriodTotals`; transfers and adjustments are neither), the month budget bar and how many category budgets are near or over (tap for Budgets), and the 5 latest entries (`EntryListRow`, shared with Activity) with "See all". Money in and Money out open Activity filtered to this month's income or expenses, so every figure can be checked entry by entry (Recent shows only the latest 5). Undo snackbars set `persist: false` and close after 5 s (Flutter keeps snackbars with an action open by default). All live from Drift. **Widget-test rule:** do database reads and writes directly in the test body, not inside `tester.runAsync`: live Drift queries on screen run in the fake-async zone and hold the database lock, so a write awaited under `runAsync` can wait forever. Use `runAsync` only for real delays (e.g. PIN hashing, `settle`). **Evening reminder (FAST-06):** Home menu, Evening reminder: a switch (asks notification permission; off with an explanation if refused) and a time (default 9 pm), stored in `app_settings.nudge_minutes` (device-only, Drift v7). `NudgeScheduler` wraps flutter_local_notifications (Android and iOS): one daily notification, inexact scheduling (no exact-alarm permission), kept across reboots (boot receiver), text in the app language and rescheduled when it changes. Our own local notification only: the app never reads other apps' notifications. **Launch actions:** `LaunchAction` (quick add expense / income) and `LaunchActionHandler` (below the app lock in `MaterialApp.builder`) open quick add from the reminder, and from shortcuts, the widget and the tile (FAST-07), once someone is signed in; until then the action waits. Android build: core library desugaring enabled for the plugin. **Shortcuts, widget, tile (FAST-07):** app-icon shortcuts "Add cash expense" and "Add Eidi" (quick_actions, Android and iOS; labels in the app language), an Android home-screen widget with one "Add entry" button (`QuickAddWidgetProvider`; shows no amounts) and an Android Quick Settings tile (`QuickAddTileService`). The widget and tile start `MainActivity` with an action extra that Flutter reads over the `home_ledger/launch` channel (`LaunchSources`); only known actions are accepted, and the app lock still shows first. Quick add is then 1 tap away (2 taps to a saved entry with a favourite). **iOS alternative (with iPhone testing):** a WidgetKit widget and an iOS 18 Control Center control, both App Intents that open `homeledger://quick-add` handled by the same `LaunchAction`; shortcuts already work on iOS. Android `compileSdk` is 37 (androidx.core 1.19); target and min SDK unchanged. **CSV export and backup (DASH-08 partial):** Home menu, Export and backup. CSV (`CsvExport`, RFC 4180, UTF-8 BOM for Urdu in Excel, formula-looking text prefixed with an apostrophe) for this month / last month / this year / everything, names in the app language, shared through the share sheet (share_plus). Backup: `VACUUM INTO` a file shared the same way (not encrypted; the screen says so). Restore (file_picker): version read from the SQLite header (newer backups refused), the copy upgraded by our migrations, refused if any row belongs to another profile, a safety copy of this phone saved first, then a merge in one transaction: missing rows added, higher `version` wins, nothing deleted. Device settings are not restored. Files never go to our server. **Insights (DASH-02 to DASH-06):** `/insights` (Home menu). Period: week (Monday start), month, quarter or year with previous/next (`InsightsPeriod`, pure). `InsightsDao` runs grouped SQL over the profile's live rows in the profile currency: by category, by purpose (spent/saved/given), by method (own method names as their own rows), top places (who/where else note, by amount or count), and daily income/expense bucketed in Dart. Charts are plain widgets (bars on one baseline, thin split bar), so they follow RTL and text scaling; each mark has its figures written beside it and a screen-reader label. Series colours (`chart_colors.dart`) are the dataviz reference slots 1-3, chosen per mode and validated with its script against our surfaces. Tapping a category opens Activity filtered to it and the period. **Budgets (BUD-01, BUD-02):** `/budgets` (Home menu). Drift v6 `budgets`; `BudgetsDao.watchMonth` finds the rows in force for a month and their spending in one SQL query; `BudgetStatus` (pure) gives under / near / over and is the same rule as the prototype. Cards show "Rs 9,000 of Rs 12,000", a bar and the state in words with an icon (not colour alone). Setting or removing a budget applies from the current month. After any expense save (form, quick add, favourite, same as yesterday) `budgetWarningAfterSave` adds the worse of the category and month-total warnings to the saved message; it never blocks saving. **One-line entry (FAST-03):** a "Type an entry" field on quick add, parsed on the device by `OneLineParser` (pure, sample-tested): first positive number is the amount (`1,500`, `2k`, `rs250`, Urdu digits), keyword tables in English, Roman Urdu and common Urdu words map to default category keys, method words (cash, card, online card, bank, Raast, JazzCash, Easypaisa, NayaPay, SadaPay) set the method and pick the matching wallet account, income words (salary, tankhwah, eidi...) switch to Income, and for gifts the other words become "who gave". It only fills the screen; the person taps Save. The text is never uploaded or logged. Learning from corrections comes later. **Payment methods (TXN-04):** built-in `PayMethod` values (stored snake_case, append-only on the server enum) plus "Other, type a name": `method = other` with `method_label` (Drift v4). Names used before appear in the picker (`TransactionsDao.usedMethodLabels`) and search matches them. NayaPay and SadaPay are also account kinds (wallet + provider) whose entries default to that method. **Favourites (FAST-02):** derived from history, not stored: `TransactionsDao.repeatSuggestions` groups live entries of one type from the last 90 days by account, category, amount and note (case and outer spaces ignored), keeps groups used at least twice whose account and category are not archived, most used then most recent, top 6. Quick add shows them as "Your usual" chips; one tap saves a copy for today (`TransactionsRepository.repeat`, tags not copied) with Undo. The `favourites` table (pin, rename, hide) arrives with favourites CRUD in Phase 2.
- **Localization:** `flutter gen-l10n` generates `lib/l10n/app_localizations*.dart` from the `.arb` files on `flutter pub get`; the generated files are committed and excluded from analysis.

## Pasted/shared message parser design
- Input only comes from the user: clipboard text after tapping **Paste**, text shared via the share sheet, or a statement file the user picks. No background access to messages.
- Parser registry: one parser class per sender style (HBL, Meezan, UBL, JazzCash, Easypaisa, SadaPay, NayaPay, etc.), each with regexes and tests using sample messages.
- Output: `ParsedTransaction{amount, type (debit/credit), accountHint, merchant, reference, balanceAfter?, timestamp}` used only to **prefill** the entry form.
- Dedup by `(amount, reference|timestamp window, account)`.
- Unknown format → generic amount guess, user fills the rest. Nothing is uploaded or logged.
- No special Play Store permission declarations are needed, since no sensitive permissions are used.

## Localization (English + Urdu from day one)
- `l10n/app_en.arb` and `l10n/app_ur.arb`, generated with Flutter's `gen-l10n`. A feature is not done until both files are complete.
- `Directionality` follows the locale; use start/end (not left/right) in layouts and mirror direction-implying icons.
- Urdu font: **Noto Naskh Arabic**, bundled (`mobile/assets/fonts/noto_naskh_arabic`, SIL OFL). Chosen over Nastaliq because it stays legible at 12–16 sp and fits fixed-height controls without clipping; revisit with native-speaker review in Phase 5. The Urdu theme (`AppTheme.build(..., urdu: true)`, applied in `MaterialApp.builder` when the locale is `ur`) keeps the same sizes, weights and colours but drops letter-spacing (it breaks Arabic-script joining) and uses the font's own line height. Each theme lists the other font as fallback, so mixed-script text renders with bundled fonts.
- Language: chosen on the first-run screen (`/welcome`, title shown in both languages, one tap) and stored in `app_settings.locale`; the router sends a first launch there while `locale` and `onboarding_completed_at` are both null. Changeable from Home (`/language`) until Settings exists. `null` locale follows the phone.
- Dates, numbers and currency formatted with `intl` per locale; Rs grouping (1,25,000) supported.
- Server sends error and notification **codes**; the app maps them to localized text.
- Tests: golden or widget tests for key screens in both languages and both directions.

## Testing strategy
- Unit tests: Money, parser, budget status, bill due-date logic, sync conflict logic.
- DAO tests with in-memory SQLite.
- Widget tests for quick add and key screens.
- Integration tests for offline → online sync.
- Backend authorization and API integration tests (family visibility, role limits, sync conflicts) against a real Postgres.

## Environments & CI
- `dev`, `staging`, `prod` API deployments with separate databases and secrets. Flutter flavors per environment.
- GitHub Actions per folder (`.github/workflows/backend.yml`, `mobile.yml`): analyze and test on PR; the mobile workflow also builds a debug APK once the Flutter project exists. Release AAB builds and store uploads wait until deployment is decided.
- Migrations reviewed and applied by the backend migration tool in CI/CD.

## Performance targets
- Cold start to Home under 2 s on a mid-range Android.
- Quick add open under 300 ms.
- Lists paginated; indexes on `(owner, occurred_on)`, `(account_id)`, `(category_id)`.
