# Developer setup (before Phase 0)

Setup for this project on Windows: an Android phone for testing and a **local PostgreSQL** database on this PC.

## 1. Run the installer script

Open **PowerShell** in `E:\HomeFinance` and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\setup\install-dev-tools.ps1
```

The script downloads installers directly from the official sites (winget is not needed), skips anything already installed, and is safe to run again. It installs:

| Tool | Source |
| --- | --- |
| Git | Latest Git for Windows release on GitHub |
| Node.js LTS (includes npm) | nodejs.org (latest LTS installer) |
| VS Code | code.visualstudio.com (user installer, added to PATH) |
| Flutter SDK (stable) | Cloned from github.com/flutter/flutter into `%USERPROFILE%\develop\flutter` and added to your PATH |
| VS Code extensions | Dart, Flutter, Prisma, ESLint, Prettier, Claude |
| PostgreSQL | **You download it**: the script opens the official installer page (EDB); see step 5 |
| Android Studio | **You download it**: the script opens developer.android.com/studio, where you accept the terms and install with default options |

If the summary says "rerun", close the window, open a **new** PowerShell and run the script again. New programs only appear on the PATH in new terminals.

## 2. Android Studio: install the SDK (one time, manual)

1. Open **Android Studio** and finish the first-run setup wizard. Choose **Standard**, which downloads the Android SDK.
2. On the Welcome screen choose **More Actions → SDK Manager**.
3. On the **SDK Platforms** tab, tick the newest stable API level, then click **Apply**.
4. On the **SDK Tools** tab, tick:
   - Android SDK Build-Tools
   - Android SDK Command-line Tools
   - Android SDK Platform-Tools
   - CMake
   - NDK (Side by side)
   - Google USB Driver (helps some phones connect)
   
   Then click **Apply**.

## 3. Accept the Android licenses

In a **new** PowerShell:

```powershell
flutter doctor --android-licenses
```

Read each license and press `y` to accept.

## 4. Set up your Android phone

1. On the phone, open **Settings → About phone** and tap **Build number** 7 times to turn on Developer options.
2. Go to **Settings → System → Developer options** and turn on **USB debugging**. Menu names vary a little by brand.
3. Connect the phone with a USB **data** cable and tap **Allow** on the "Allow USB debugging?" prompt.
4. Check that Flutter sees it:
   ```powershell
   flutter devices
   ```
   If the phone isn't listed, install your phone maker's USB driver (Samsung, Xiaomi, Oppo, etc.) or try another cable or port.

Optional: Android 11 and newer also support **Wireless debugging**, so you can test without a cable once paired.

## 5. Install PostgreSQL and create the databases

1. On the page the script opened (enterprisedb.com, linked from postgresql.org), download the **latest PostgreSQL version for Windows x86-64** and run the installer.
2. Keep the defaults:
   - components: PostgreSQL Server, pgAdmin 4, Command Line Tools (Stack Builder is not needed)
   - port **5432**
   - choose a password for the **postgres** user and keep it somewhere safe
   - untick "Launch Stack Builder" at the end
3. You **don't** need to add PostgreSQL to your PATH (your PATH is already long). The setup script finds it by itself.
4. Create the project's database user and databases:
   ```powershell
   cd E:\HomeFinance
   powershell -ExecutionPolicy Bypass -File .\setup\create-local-db.ps1
   ```
   It asks for the postgres password, then a new password for the `home_ledger` user. It creates:
   - `home_ledger_dev`, for development
   - `home_ledger_test`, for automated tests
   
   The `home_ledger` user can create databases, which Prisma needs for its migration checks.
5. **Don't paste passwords into chat or commit them.** In Phase 0 the connection strings go into `backend/.env`, which `.gitignore` excludes:
   ```
   DATABASE_URL="postgresql://home_ledger:<your-password>@localhost:5432/home_ledger_dev"
   TEST_DATABASE_URL="postgresql://home_ledger:<your-password>@localhost:5432/home_ledger_test"
   ```
   If the password contains `@ : / # ? &`, URL-encode those characters.
6. PostgreSQL runs as a Windows service and starts automatically. If the API can't connect later, open `services.msc` and check that **postgresql-x64-NN** is running.

To browse the data, use **pgAdmin 4** (installed with PostgreSQL), connecting to `localhost:5432` as `home_ledger`.

## If `flutter` isn't recognised in new terminals

Your PATH is too long, so Windows drops Flutter's entry. Run `setup\fix-path.ps1`: it backs up your PATH, removes duplicates and dead folders from your **user** PATH (with your confirmation), and puts Flutter first. Then sign out and back in.

## 6. Check everything

```powershell
git --version
node --version
npm --version
flutter doctor
flutter devices
```

`flutter doctor` should show ✓ for Flutter, Android toolchain and Android Studio. These warnings are fine for now:
- **Visual Studio** (only needed for Windows desktop apps)
- **Chrome** (only needed for Flutter web)
- **Xcode** (only exists on a Mac; iPhone work is deferred)

## 7. Start Phase 0

Open `E:\HomeFinance` in VS Code, open the Claude extension, and ask:

> Start Phase 0 from ROADMAP.md.

Have your `home_ledger` password ready to put into `backend/.env` yourself when Claude creates it.

## 8. Install Claude Code plugins (design and Flutter skills)

In the Claude extension in VS Code, with `E:\HomeFinance` open, type these one at a time:

```
/plugin marketplace add flutter/agent-plugins
/plugin install dart-flutter@dart-flutter
/plugin marketplace add anthropics/claude-plugins-official
/plugin install frontend-design@claude-plugins-official
/plugin marketplace add anthropics/knowledge-work-plugins
/plugin install design@knowledge-work-plugins
```

Then type `/plugin` to check that all three are installed and enabled. `CLAUDE.md` tells Claude which skill to use in each phase, so you don't need to name them.

| Plugin | Publisher | Track record (November 2026) |
| --- | --- | --- |
| dart-flutter | Flutter team (official partner) | about 3.2K GitHub stars; recommended in the Flutter docs |
| frontend-design | Anthropic | about 18.9K installs; repository about 47K stars |
| design | Anthropic | official Anthropic plugin (numbers not found) |

## 9. Try sign-in on your phone, and turn on Google sign-in (optional)

**Email sign-in works now.** Start the API (`cd backend && npm run dev`), connect the phone by USB, then:

```
adb reverse tcp:3000 tcp:3000
cd mobile && flutter run --flavor dev
```

Pick a language, enter your email, and type the 6-digit code from the email.

**Google sign-in** needs two OAuth clients from Google Cloud Console (https://console.cloud.google.com → APIs & Services → Credentials). Until you add them, the Google button stays hidden.

1. If asked, set up the **OAuth consent screen** first: External, app name "Home Ledger", your email as support and developer contact, and add yourself as a test user.
2. **Create credentials → OAuth client ID → Web application**, name it "Home Ledger server". No URLs are needed. Copy its **client ID** (ends in `.apps.googleusercontent.com`). This is the one the API checks against.
3. Get your debug signing SHA-1:
   ```
   cd mobile/android
   ./gradlew signingReport
   ```
   Copy the `SHA1:` line under `Variant: devDebug`.
4. **Create credentials → OAuth client ID → Android**, name it "Home Ledger dev". Package name `com.homeledger.app.dev`, and paste the SHA-1. Nothing to copy from this one: Google uses it to recognise the app.
5. In `backend/.env`, set `GOOGLE_CLIENT_IDS=<the Web client ID>` and restart the API.
6. Run the app with the same Web client ID:
   ```
   cd mobile && flutter run --flavor dev --dart-define=GOOGLE_SERVER_CLIENT_ID=<the Web client ID>
   ```

Client IDs aren't secret, but keep `.env` out of git as usual. Staging and production need their own Android clients (their package names and release SHA-1s) when deployment happens.
