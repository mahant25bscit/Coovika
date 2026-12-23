# Cookiva – Development Plan

> **Single Source of Truth:** This file tracks architecture, milestones, task statuses, decisions, blockers, and verification results for **Cookiva** (Culture & Heritage traditional recipe discovery app).
>
> **Status Legend:**
> - `[ ]` Pending
> - `[/]` In Progress
> - `[x]` Completed
> - `[!]` Blocked

---

## 1. Project Overview

- **Application Name:** Cookiva
- **Domain:** Culture & Heritage
- **Framework / Language:** Flutter / Dart (Material 3, Light & Dark themes)
- **Target Platforms:** Android (Primary), Web (Preserved if compatible without compromising Android)
- **Offline Requirement:** 100% offline-first; no mandatory external APIs; clearly identified curated sample cultural recipe dataset bundled locally.
- **Flutter Workspace:** `Source-Code/` (all `flutter` commands execute inside `Source-Code/`)
- **Screenshots Directory:** `assets/screenshots/` (`01-splash.png` … `06-settings.png`)
- **Release Artifacts:** `apk/cookiva-1.0.0.apk`, `apk/cookiva-1.0.0.aab`

---

## 2. Environment & Template Audit Summary

### Tooling Audit (Observed 2026-12-17)

| Tool / Component | Status | Observed Details |
| :--- | :--- | :--- |
| **Flutter SDK** | `[x]` Installed (not on global PATH) | Found at `C:\flutter\flutter\bin` (`Flutter 3.50.3`, Dart `3.14.3`). Prepended to `PATH` per shell invocation (`$env:Path = "C:\flutter\flutter\bin;$env:Path"`). |
| **Dart SDK** | `[x]` Installed | Bundled with Flutter SDK (`3.14.3`); used via `flutter analyze` / `flutter test`. |
| **Android SDK** | `[x]` Installed | Located at `C:\Users\MAHANT\AppData\Local\Android\Sdk` (`android-35`, `android-36`, `android-36.1`, `android-37.0`, `build-tools 36.0.0`, `platform-tools` / `adb` v1.0.41, `emulator`, `ndk`, `licenses`). `adb` is not on `PATH`. NDK `28.2.13676358` was a broken partial install (stub with only `.installer/.installData`); the stub was removed and AGP re-downloaded the NDK automatically during the release build. |
| **Android Emulator / Device** | `[!]` None Configured | `emulator.exe -list-avds` returned no AVDs and no physical device is connected. Android runtime testing and device screenshots remain blocked; screenshots were captured from the release web build in headless Chrome instead. |
| **Java / JDK** | `[x]` Installed (not on global PATH) | Android Studio JBR `21.0.10` at `C:\Program Files\Android\Android Studio\jbr`, supplied per shell via `JAVA_HOME` (verified working for Gradle). Oracle `jdk-27` at `C:\Program Files\Java\jdk-27` was not used. |
| **Git** | `[x]` Installed / `[!]` No `.git` | `git version 2.56.0.windows.1` installed, but `d:\Mobile app develoment kprcas\Coovika` has no `.git` directory or `origin` remote yet. No commits have been made. |
| **Python** | `[x]` Installed | `Python 3.13.15` available for `update_changelog.py`. |
| **VS Code** | `[x]` Installed | `code.cmd` available. |

### Keylogger Component Status (`setup/keylogger/`)

- **Role:** Separate college-required educational Windows component (`WH_KEYBOARD_LL` hook in `setup/keylogger/Windows/klog_main.cpp` with `build.ps1`, `run.ps1`, `check.ps1`). Never integrated into `Source-Code/` or Cookiva.
- **Current State:** `klog_main.exe` (`143,952` bytes) exists from template extract (gitignored); `klog.exe` not built; `setup/keylogger/Windows/logs/` contains only `.gitkeep` (no `.log` files); no keylogger process running.
- **Safety Guardrail:** Do not build or execute automatically during Cookiva development. Any college demonstration must be explicitly authorised in a dedicated test environment, using only authorised metadata in `CHANGELOG.md` without reproducing captured keystrokes.

### Template vs. Antigravity Incompatibilities Identified

1. **`opencode.json` / `setup/AGENTS.md`**: Configured for OpenCode, not Antigravity. Bridged via `.agents/skills/commit/SKILL.md` while keeping `setup/` intact.
2. **Missing `.git` repository**: Blocks `/commit` and `update_changelog.py --from-git` until `git init` and remote `origin` are set up with user permission.
3. **`PROMPT.md` `IMPLEMENTATION_PLAN.md` vs. `plan.md`**: Consolidated solely into root `plan.md` to avoid duplicate tracking files.
4. **Screenshot workflow**: `PROMPT.md` references Windows desktop capture of Chrome; Cookiva prioritizes Android emulator/device screenshots (`adb exec-out screencap -p` / Device Hub) with Chrome web fallback if needed.

---

## 3. Architecture & Technical Decisions

### Architectural Decisions Log

- **AD-01 (State Management):** Use Flutter's built-in `ChangeNotifier` + `ListenableBuilder` / `InheritedNotifier` pattern (`AppStateController`, `ExploreController`, `SettingsController`) to avoid heavy third-party state libraries and keep dependencies minimal.
- **AD-02 (Local Persistence):** Use `sqflite` + `path` for offline SQLite storage of recipes, categories, and favourites on Android, plus `shared_preferences` for theme mode and lightweight preferences. Wrap database access behind a `RecipeRepository` interface with a `SharedPreferences`/in-memory fallback for Web (`kIsWeb`) so Web builds remain compatible without compromising Android SQLite.
- **AD-03 (Offline Imagery & Fonts):** Bundle curated local recipe images under `Source-Code/assets/images/recipes/` (declared in `pubspec.yaml`) with graceful placeholder/error fallback widgets. Avoid network-dependent font or image loading (`google_fonts` network calls) so the app works reliably offline.
- **AD-04 (Navigation):** `SplashScreen` -> `MainShell` with Material 3 `NavigationBar` containing 5 destinations: **Home**, **Explore**, **Categories**, **Favourites**, **Settings**. Push `RecipeDetailsScreen` onto the root navigator with smooth transitions.
- **AD-05 (Design Tokens):** Material 3 (`useMaterial3: true`) with warm cream (`#FAF6F0` light / `#1A1512` dark), terracotta primary (`#C65D3B`), earthy brown secondary (`#5D4037`), subtle herb green accent (`#4E6E58`), `16px`–`20px` rounded cards, soft elevation, and accessible contrast/touch targets (`>= 48dp`).

### Planned Dependencies (`Source-Code/pubspec.yaml`)

| Package | Purpose | Justification |
| :--- | :--- | :--- |
| `sqflite` | Android local SQLite database | Reliable offline relational storage for recipes, categories, and persistent favourites. |
| `path` | File path resolution | Cross-platform safe database path joining for `sqflite`. |
| `shared_preferences` | Key-value settings persistence | Persists light/dark/system theme preference and web-fallback state cleanly. |
| `flutter_test` (SDK) | Unit & widget testing | Built-in testing framework for models, repositories, navigation, and UI widgets. |

### Target Folder Structure (`Source-Code/lib/`)

```text
Source-Code/lib/
├── main.dart
├── app.dart
├── core/
│   ├── theme/
│   │   ├── app_colors.dart
│   │   ├── app_typography.dart
│   │   └── app_theme.dart
│   ├── constants/
│   │   └── app_constants.dart
│   ├── utils/
│   │   └── time_formatter.dart
│   └── database/
│       └── database_helper.dart
├── models/
│   ├── recipe.dart
│   └── recipe_category.dart
├── data/
│   ├── sources/
│   │   ├── sample_categories.dart
│   │   └── sample_recipes.dart
│   └── repositories/
│       ├── recipe_repository.dart
│       └── settings_repository.dart
├── services/
│   └── cookiva_state.dart
├── widgets/
│   ├── recipe_card.dart
│   ├── recipe_image.dart
│   ├── category_chip.dart
│   ├── empty_state_view.dart
│   └── section_header.dart
└── features/
    ├── splash/
    │   └── splash_screen.dart
    ├── shell/
    │   └── main_shell.dart
    ├── home/
    │   └── home_screen.dart
    ├── explore/
    │   └── explore_screen.dart
    ├── categories/
    │   └── categories_screen.dart
    ├── recipes/
    │   └── recipe_details_screen.dart
    ├── favourites/
    │   └── favourites_screen.dart
    └── settings/
        └── settings_screen.dart
```

---

## 4. Development Roadmap & Task Tracker

### Phase 0: Pre-Implementation Analysis & Planning
- [x] **P0** Analyse complete existing template directory structure (`Source-Code/`, `assets/`, `apk/`, `setup/`, `.agents/`)
- [x] **P0** Inspect existing template documentation (`PROMPT.md`, `README.md`, `CHANGELOG.md`, `setup/AGENTS.md`, `setup/README.md`, `opencode.json`)
- [x] **P0** Audit installed tools (Flutter, Dart, Android SDK, Java/JBR, Git, Python, VS Code, ADB/AVDs)
- [x] **P0** Inspect keylogger component (`setup/keylogger/`) and document safe, separate educational usage rules
- [x] **P0** Identify template vs. Antigravity incompatibilities
- [x] **P0** Design Cookiva data models, persistence strategy, UI theme, screens, and folder architecture
- [x] **P0** Create `plan.md` at project root
- [x] **P0** Obtain user approval of `plan.md` and resolve external environment blockers (Flutter SDK path, `.git` init/remote, Android AVD/device)

### Milestone M1 – Environment & Project Foundation
**Priority:** P0 | **Target Verification:** `flutter doctor`, `flutter create`, `flutter analyze` (0 errors), `flutter test` passes
- [x] **M1.1** Verify Flutter & Dart SDK availability (`C:\flutter\flutter\bin`) — Flutter 3.50.3 / Dart 3.14.3
- [x] **M1.2** Configure Java (`JAVA_HOME` -> Android Studio JBR 21) and Android SDK / `adb` availability if needed — supplied per shell via `JAVA_HOME` and `ANDROID_HOME`; Gradle release build confirmed working with JBR 21
- [ ] **M1.3** Initialize Git repository (`git init`, verify `.gitignore`, configure `origin` remote with user approval) — **blocked:** awaiting user confirmation to `git init` and remote URL (template expected an existing repo, but `.git` is absent)
- [x] **M1.4** Scaffold Flutter project inside `Source-Code/` (`flutter create . --project-name cookiva --org com.cookiva.app --platforms=android,web`)
- [x] **M1.5** Inspect generated `pubspec.yaml`, `android/` Gradle settings (minSdk/compileSdk/namespace), and `AndroidManifest.xml` (app label `Cookiva`) — namespace/applicationId set to `com.cookiva.app`; manifest has `android:label="Cookiva"` and no `INTERNET` permission; version `1.0.0+1`
- [x] **M1.6** Add verified dependencies (`sqflite`, `path`, `shared_preferences`) to `Source-Code/pubspec.yaml` and run `flutter pub get` — also `material_ui ^1.1.0` (UI import layer), `cupertino_icons`; dev deps `flutter_lints`, `sqflite_common_ffi ^2.3.6` (desktop SQLite tests)
- [x] **M1.7** Create feature-based `Source-Code/lib/` directory skeleton and `Source-Code/assets/images/recipes/` directory — 27 recipe artworks + app/launcher/web icons generated offline by `tool/generate_assets.py`
- [x] **M1.8** Run `flutter analyze` and baseline `flutter test` to confirm clean compilation — `flutter analyze`: No issues found!

### Milestone M2 – UI Foundation, Theme & Splash/Navigation
**Priority:** P0 | **Target Verification:** `flutter analyze`, widget tests for theme & navigation, screenshot `assets/screenshots/01-splash.png`
- [x] **M2.1** Implement Material 3 color palette (`app_colors.dart`: warm cream, terracotta, earthy brown, subtle green)
- [x] **M2.2** Implement typography hierarchy (`app_typography.dart`) and complete light/dark `ThemeData` (`app_theme.dart`)
- [x] **M2.3** Create reusable UI components (`recipe_image.dart` with offline asset + graceful placeholder/error fallback, `recipe_card.dart`, `category_chip.dart`, `empty_state_view.dart`, `section_header.dart`) — plus `dietary_mark.dart` and `clear_favourites_dialog.dart`
- [x] **M2.4** Build `SplashScreen` with Cookiva branding/logo, smooth entrance animation, and transition to `MainShell`
- [x] **M2.5** Build `MainShell` with responsive Material 3 `NavigationBar` (`Home`, `Explore`, `Categories`, `Favourites`, `Settings`)
- [x] **M2.6** Configure `app.dart` and `main.dart` with light/dark theme switching support
- [x] **M2.7** Run `flutter analyze`, run widget tests, and capture `01-splash.png` — splash captured from the release web build in headless Chrome at 412×915 @2× (no Android emulator available)

### Milestone M3 – Core Application Screens UI
**Priority:** P0 | **Target Verification:** `flutter analyze`, navigation/widget tests across all 5 tabs, screenshots `02-home.png`, `03-explore.png`, `06-settings.png`
- [x] **M3.1** Build `HomeScreen` (greeting header, interactive search bar, featured recipes carousel, popular dishes, explore-by-category section, regional collections, recently added recipes, favourite shortcuts)
- [x] **M3.2** Build `ExploreScreen` (recipe grid/list, search bar, category filter chips, region filter chips, dietary filter, sort selector, empty state)
- [x] **M3.3** Build `CategoriesScreen` (data-driven grid for Breakfast, Lunch, Dinner, Snacks, Traditional Sweets, Festival Foods, Vegetarian, Non-Vegetarian, Regional Specialties)
- [x] **M3.4** Build `FavouritesScreen` layout (saved recipes grid/list, remove action, meaningful empty state)
- [x] **M3.5** Build `SettingsScreen` (theme selector Light/Dark/System, About Cookiva, Offline & Privacy info, App Version `1.0.0`, cultural sample-data notice) — also "Offline & privacy details", "Clear all favourites" and the cultural sample-collection sheet
- [x] **M3.6** Verify responsive layouts on narrow phone and wide/tablet viewports — widget tests cover all five tabs on the narrow 390×844 viewport and the default wide (800×600) test surface; no overflow errors (fixed `recipe_card.dart` metadata row and Home greeting label overflow found during testing). No physical tablet/landscape device run (see M6.5).
- [x] **M3.7** Run `flutter analyze`, run widget tests, and capture `02-home.png`, `03-explore.png`, `06-settings.png` — screenshots captured from the release web build in headless Chrome (412×915 @2×)

### Milestone M4 – Recipe Data Models, Sample Heritage Catalog & Details
**Priority:** P0 | **Target Verification:** `flutter analyze`, unit tests for models/search/filters, screenshot `04-recipe-details.png`
- [x] **M4.1** Implement `Recipe` and `RecipeCategory` immutable data models (`id`, `name`, `description`, `image`, `category`, `region`, `culturalOrigin`, `preparationTime`, `cookingTime`, `servings`, `ingredients`, `instructions`, `cookingTips`, `isVegetarian`, `isFeatured`, `isPopular`, `createdAt`)
- [x] **M4.2** Curate rich, clearly labeled sample cultural heritage recipe dataset (`sample_categories.dart`, `sample_recipes.dart`) covering all 9 categories and multiple regions without fabricated historical claims — 27 recipes, 9 categories, 14 regions; "curated sample collection" notice shown in-app and in `README.md`
- [x] **M4.3** Bundle offline dish photography/artwork assets in `Source-Code/assets/images/recipes/` and register in `pubspec.yaml` — 27 original illustrated artwork PNGs (800×600) generated offline by `tool/generate_assets.py`, registered under `assets/images/` and `assets/images/recipes/`
- [x] **M4.4** Implement `RecipeDetailsScreen` (hero image, title, short description, cultural origin card, region badge, prep/cook/servings stats, checkable ingredients, numbered step-by-step instructions, cooking tips, favourite toggle button)
- [x] **M4.5** Wire working search, multi-criteria filtering (category, region, vegetarian), and sorting across `HomeScreen`, `CategoriesScreen`, and `ExploreScreen` — shared `RecipeQuery` + `ExploreController`
- [x] **M4.6** Run `flutter analyze`, unit & widget tests, and capture `04-recipe-details.png` — screenshot shows Butter Chicken details with hero artwork, stat card, cultural roots and ingredient checklist

### Milestone M5 – Local Persistence & Offline Support
**Priority:** P0 | **Target Verification:** `flutter analyze`, database/persistence tests, restart persistence verification on Android, screenshot `05-favourites.png`
- [x] **M5.1** Implement `DatabaseHelper` (`sqflite`) with schema creation, idempotent initial recipe/category seeding, and safe migrations
- [x] **M5.2** Implement `RecipeRepository` (SQLite-backed on Android; `SharedPreferences`/memory fallback on Web) with CRUD/query/favourite operations — `SqliteRecipeRepository` (`sqflite`) and `PreferencesRecipeRepository` selected by `createDefaultRecipeRepository()`
- [x] **M5.3** Implement `SettingsRepository` (`shared_preferences`) for persisting Light/Dark/System theme across app restarts
- [x] **M5.4** Wire `CookivaState` (`ChangeNotifier`) across all screens for reactive favourite toggling, category filtering, and theme updates — exposed via `CookivaScope` (`InheritedNotifier`)
- [/] **M5.5** Verify offline operation (airplane mode / zero network calls) and favourite + theme persistence across cold app restarts — **partially verified:** offline by construction (no HTTP client, no `INTERNET` permission; all data/artwork bundled) and persistence verified by automated tests (file-backed SQLite close/reopen test, new `PreferencesRecipeRepository` instance, `CookivaState` reload from `SharedPreferences`). On-device airplane-mode / cold-restart check is **blocked** by the missing Android emulator/device.
- [x] **M5.6** Run `flutter analyze`, persistence tests, and capture `05-favourites.png` — screenshot shows Butter Chicken saved in Favourites ("1 saved recipe kept on this device")

### Milestone M6 – Comprehensive Testing, Accessibility & Polish
**Priority:** P1 | **Target Verification:** `flutter analyze` (0 issues), all unit/widget/integration tests pass on Android emulator/device
- [x] **M6.1** Write unit tests for `Recipe` serialization, search/filter/sort logic, and `RecipeRepository` — `models_test.dart`, `recipe_query_test.dart`, `repositories_test.dart` (incl. SQLite via `sqflite_common_ffi`), `explore_controller_test.dart`, `cookiva_state_test.dart`
- [x] **M6.2** Write widget tests for `SplashScreen`, `HomeScreen`, `ExploreScreen`, `CategoriesScreen`, `RecipeDetailsScreen`, `FavouritesScreen`, and `SettingsScreen` — `widget_test.dart`
- [x] **M6.3** Audit all visible buttons and interactive controls (zero decorative/non-functional controls) — every button/chip/heart/menu/search/sheet/dialog has a handler covered by widget tests
- [x] **M6.4** Audit error states, empty states, loading states, image fallbacks, smooth transitions, and accessibility (touch targets `>= 48dp`, semantics, contrast in both light & dark themes) — loading, retry error state, empty search/favourites states, `RecipeImage` fallback, labelled semantics, 48dp minimum controls, Material 3 light & dark palettes
- [!] **M6.5** Test on Android emulator or physical device across portrait/different screen sizes and both themes — **blocked:** no AVD, system image or connected Android device on this machine. Substitute verification: widget tests across narrow-phone and wide viewports + both themes, and headless-Chrome screenshots of the release web build.
- [x] **M6.6** Run full `flutter analyze` and `flutter test` and resolve all warnings/errors — `flutter analyze`: No issues found!; `flutter test`: 122 tests passed (0 failures, 0 skipped)

### Milestone M7 – Release Build, Artifacts & Final Documentation
**Priority:** P0 | **Target Verification:** Clean `flutter analyze`, `flutter test`, release `.apk` and `.aab` generated, sizes and hashes reported
- [x] **M7.1** Configure Android release app icon, app name (`Cookiva`), and version (`1.0.0+1`) — launcher icons (light/dark), splash background colors, `android:label="Cookiva"`, `namespace`/`applicationId` `com.cookiva.app`, version from `pubspec.yaml` (`versionName=1.0.0`, `versionCode=1`); verified with `aapt2 dump badging`
- [x] **M7.2** Run final `flutter analyze` and `flutter test` — `flutter analyze`: **No issues found!**; `flutter test`: **122 tests passed** (`00:41 +122: All tests passed!`)
- [x] **M7.3** Build Android release APK (`flutter build apk --release`) and copy to `apk/cookiva-1.0.0.apk` — `√ Built build\app\outputs\flutter-apk\app-release.apk (53.5MB)`; copied (56,046,738 bytes, SHA-256 `FE8A75F2AC2A26CCA4F875E58E9ECB2EB12C6BC8B69BF36CCF2A4FF052CD0FEA`)
- [x] **M7.4** Build Android release App Bundle (`flutter build appbundle --release`) and copy to `apk/cookiva-1.0.0.aab` — `√ Built build\app\outputs\bundle\release\app-release.aab (53.1MB)`; copied (55,711,407 bytes, SHA-256 `ECE4B95B36E070331BFEF090A18475536BC1D66A5B15E4B8FFE9FA580100A8AD`). Note: the first `appbundle` attempt failed only in Flutter's post-build `apkanalyzer` verification because the Android SDK had no `cmdline-tools`; installed `cmdline-tools;latest` into the SDK and the command then exited 0.
- [x] **M7.5** Verify all 6 screenshots (`01-splash.png` … `06-settings.png`) exist in `assets/screenshots/` — all six captured from the release web build in headless Chrome at 412×915 @2× and visually reviewed (splash, home, explore, recipe details, favourites with a saved recipe, settings); no Android emulator was available for native captures
- [/] **M7.6** Update `README.md` / `CHANGELOG.md` (with user permission before any commit/push) and report exact artifact sizes and keylogger status separately — root `README.md` rewritten with overview, structure, run/build instructions and screenshot table; `CHANGELOG.md` intentionally left untouched because entries are produced by the commit workflow, which is blocked until the repository is initialised. Artifact sizes/hashes and keylogger status are reported in section 6 and in the hand-off message.

---

## 5. Active Blockers & Risks

1. **[Resolved] Flutter & Dart SDK missing from `PATH`:** SDK found at `C:\flutter\flutter\bin` (Flutter 3.50.3 / Dart 3.14.3) and prepended to `PATH` in each build/test shell. Not added to the machine-wide `PATH` (no system change made); commands need `$env:Path = "C:\flutter\flutter\bin;$env:Path"` unless added permanently by the user.
2. **[Blocker] No Android AVD or connected device:** Android Studio SDK is present (`C:\Users\MAHANT\AppData\Local\Android\Sdk`), but no AVD or system image exists (`emulator -list-avds` is empty) and no physical device is attached. Affects only on-device runtime checks: M5.5 cold-restart/airplane-mode verification on Android, M6.5 device testing across screen sizes/themes, and Android-native screenshots. Substitute verification performed: 122 automated tests (incl. file-backed SQLite persistence and wide/narrow phone viewports) and six screenshots of the release web build rendered in headless Chrome at 412×915 @2×.
3. **[Blocker] Git repository not initialized:** `.git` is absent at project root and no `origin` remote exists; no commits, changelog entries or pushes have been made. Requires user confirmation to run `git init` and provide a remote URL. Per the commit-checkpoint rule, changed files are listed for the user's reply instead.
4. **[Resolved] Java `PATH` ordering:** Gradle is always invoked with `JAVA_HOME=C:\Program Files\Android\Android Studio\jbr` (JBR 21), avoiding the Oracle `javapath` shim.
5. **[Resolved] Malformed Android NDK stub (`CXX1101`):** `Sdk\ndk\28.2.13676358` contained only a stale `.installer/.installData` marker from an interrupted 2026-07-24 install, so Gradle failed during configuration (both with and without `ndkVersion = flutter.ndkVersion`). Removed the broken stub; AGP re-downloaded NDK 28.2.13676358 during the release build (AGP also auto-installed CMake 3.22.1). Also set `namespace`/`applicationId` to `com.cookiva.app`, moved `MainActivity.kt` to `kotlin/com/cookiva/app/` and removed the unused `ndkVersion` line from `android/app/build.gradle.kts` (Cookiva has no native sources).
6. **[Resolved] Kotlin incremental-cache failure on Windows:** `:shared_preferences_android:compileReleaseKotlin` failed with "Could not close incremental caches … class-fq-name-to-source.tab, source-to-classes.tab, internal-name-to-source.tab". Added `kotlin.incremental=false` to `Source-Code/android/gradle.properties`; the next release build succeeded.
7. **[Resolved] Missing `cmdline-tools` blocked the `appbundle` verification step:** Gradle produced the AAB but `flutter build appbundle --release` exited 1 with "Release app bundle failed to strip debug symbols from native libraries" because Flutter's post-build check needs `cmdline-tools/latest/bin/apkanalyzer.bat`, and the SDK had no `cmdline-tools`. The AAB already contained `libapp.so.sym` / `libflutter.so.sym` for every ABI. Installed `cmdline-tools;latest` (win 17093898) into `Sdk\cmdline-tools\latest`; the command then finished with exit code 0.
8. **[Note] Release signing uses the Flutter debug keystore** (template default, documented in `apk/README.md`); a production keystore is required before store publishing.
9. **[Note] Keylogger (separate college component, `setup/keylogger/`):** `check.ps1` reports `BUILT no / RUNNING no / LOGGING no` (`klog.exe` not built, `logs/` contains only `.gitkeep`). It was not built or started automatically, per the safety guardrail above.
10. **[Note] SDK/tool changes made outside the workspace:** `Source-Code/` and root docs changed inside the workspace; additionally the local Android SDK at `C:\Users\MAHANT\AppData\Local\Android\Sdk` had the broken `ndk\28.2.13676358` stub removed and now contains the AGP-installed NDK `28.2.13676358`, CMake `3.22.1`, and `cmdline-tools\latest`. Flutter's `PATH`/`JAVA_HOME`/`ANDROID_HOME` were only set per shell, not machine-wide.

---

## 6. Verification Results & Release Artifacts

### Final Checks (2026-12-17)

| Check | Command | Result |
| :--- | :--- | :--- |
| Static analysis | `flutter analyze` | `No issues found! (ran in 38.4s)` |
| Automated tests | `flutter test` | `00:41 +122: All tests passed!` (0 failures, 0 skipped) |
| Release web build | `flutter build web --release` | Succeeded; served locally on `127.0.0.1:8088` for screenshot capture |
| Release APK | `flutter build apk --release` | `√ Built build\app\outputs\flutter-apk\app-release.apk (53.5MB)` |
| Release AAB | `flutter build appbundle --release` | `√ Built build\app\outputs\bundle\release\app-release.aab (53.1MB)` |
| APK metadata | `aapt2 dump badging apk/cookiva-1.0.0.apk` | `package: name='com.cookiva.app' versionCode='1' versionName='1.0.0'`, `targetSdkVersion:'36'`, `application-label:'Cookiva'`, native code `arm64-v8a`, `armeabi-v7a`, `x86_64`; only AndroidX's internal `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` — **no `INTERNET` permission** |
| AAB contents | Zip inspection | 424 entries; `base/lib/{arm64-v8a,armeabi-v7a,x86_64}/libapp.so` + `libflutter.so`; `BUNDLE-METADATA/.../libapp.so.sym` and `libflutter.so.sym` present for each ABI |

### Release Artifacts

| Artifact | Size (bytes) | Size (MiB) | SHA-256 |
| :--- | ---: | ---: | :--- |
| `apk/cookiva-1.0.0.apk` | 56,046,738 | 53.45 | `FE8A75F2AC2A26CCA4F875E58E9ECB2EB12C6BC8B69BF36CCF2A4FF052CD0FEA` |
| `apk/cookiva-1.0.0.aab` | 55,711,407 | 53.13 | `ECE4B95B36E070331BFEF090A18475536BC1D66A5B15E4B8FFE9FA580100A8AD` |

### Screenshots (`assets/screenshots/`)

| File | Content | Source |
| :--- | :--- | :--- |
| `01-splash.png` | Cookiva logo, "Recipes. Roots. Stories.", "A curated journey through India's culinary heritage" | Release web build, headless Chrome 412×915 @2× |
| `02-home.png` | Home: greeting, search, featured carousel (Masala Dosa), categories, regional collections | Same |
| `03-explore.png` | Explore: search, category/region/diet chips, sort menu, "27 of 27 recipes" grid | Same |
| `04-recipe-details.png` | Butter Chicken details: hero artwork, tags, stats, cultural roots, ingredient checklist | Same |
| `05-favourites.png` | Favourites: "1 saved recipe kept on this device" with Butter Chicken card | Same |
| `06-settings.png` | Settings: theme selector (System), offline & privacy, clear favourites (1 saved), about | Same |

> Screenshot caveat: no Android AVD, system image or physical device is available on this machine, so all six screenshots come from the release web build rendered in headless Chrome (captured by `Source-Code/tool/capture_screenshots.mjs`, a Node built-ins-only CDP script saved alongside the offline artwork generator). They are real captures of the app, not mock-ups.

### Keylogger Status (separate college component, reported separately)

`setup/keylogger/Windows/check.ps1` output at hand-off:

```text
BUILT      no
RUNNING    no  (klog.exe is missing - run build.ps1 first)
LOGGING    no  (no .log files in logs/)
```

No keylogger process was built or started during development (per the safety guardrail); `setup/keylogger/Windows/logs/` contains only `.gitkeep`.

### Git / Commit Status

- Workspace is **not** a git repository (`.git` absent, no `origin` remote): 0 commits, 0 pushes, no new `CHANGELOG.md` entries.
- Per the commit-checkpoint rule, changed files are listed for the user's reply; no staging/commit/push was performed.

---

## 7. Phase 8 — Cook, Plan & Discover (2026-12-18)

> Appended without altering the Phase 0–7 history above. Everything in Phase 8 stays offline-first: no account, cloud, external API, network content or Android `INTERNET` permission was added.

### 7.1 Scope Delivered

- **Guided Cooking Mode:** one instruction at a time with step counter, progress bar, tappable step dots, optional ingredients accordion, per-step countdown timers, manual presets (`1`, `3`, `5`, `10` min) and a custom `1–180` minute timer. Timer states: Start / Pause / Resume / Reset / Change timer. When a timer finishes, an in-app banner (`Timer finished — Step N`, with `View step` and dismiss) and the step panel alert the cook. Timers run only while the Cooking Mode screen is open; no wakelock or notification permission is requested.
- **Adjustable servings & ingredient scaling:** the details screen has a servings stepper clamped to `1–12`, a `Scaled from N` hint, an `Original (N)` reset control and a note explaining scaling. Only unambiguous leading numeric quantities are scaled; text quantities (`to taste`, `a few`, `juice of half a lemon`) stay as written, and attached Unicode fractions such as `1½` are deliberately left untouched. Original strings are shown verbatim at the original servings value.
- **Weekly meal planner:** Monday-start weeks with previous/next week navigation, `Back to today`, a seven-day strip, and four slots per day (Breakfast, Lunch, Dinner, Snacks). One recipe per `(date, slot)`; occupied slots can be replaced or removed. Recipes open in a searchable picker; the details screen has a `Plan meal` bottom sheet defaulting to today + dinner and showing replacement / already-planned notices.
- **Automatic shopping list:** generated from all planned meal occurrences. Numeric items are combined only when they share a canonical unit and normalized ingredient name; identical plain-text lines are grouped with `× N`; compound, ambiguous or unparseable lines stay separate under stable `raw:<recipeId>:<index>` keys. Items are grouped into shop aisles. Users can add manual items, check/uncheck or remove individual items, and clear checked items. The list auto-generates once on first open when empty and a plan exists; regenerating asks for confirmation and merges by stable `autoKey`, keeping manual items and preserving checked state for surviving auto items.
- **Heritage stories:** one illustrative story per region present in the bundled catalogue (14 regions), derived only from existing bundled `culturalOrigin` notes. Every index card, story screen and details card carries the illustrative curated sample notice. The existing `Cultural roots` card is preserved and a new `Heritage & story` card links to the region story; story screens link back to the recipes in that region.
- **Recipe sharing:** pure `RecipeShareFormatter` builds plain text (title, category/region/diet, description, times/servings, ingredients, method, tips and a clearly labelled sample heritage note) with no private data or links. The share sheet shows a preview with `Share` and `Copy text`; sharing uses `share_plus` and falls back to clipboard copying if the platform share sheet fails or is unavailable.
- **Home entry points:** a compact quick-action row (`Meal planner`, `Shopping list`, `Heritage stories`) added on Home. The existing five-tab `NavigationBar` and tab layout are unchanged.

### 7.2 Phase 8 Task Tracker

- [x] **P8.1** Add `IngredientQuantity`, `IngredientParser` and `IngredientScaler` with conservative parsing, range/fraction handling and `1–12` clamping; unit tests added.
- [x] **P8.2** Add optional `Recipe.stepTimers` (JSON + SQLite map support) and explicit timer metadata for 26 of 27 sample recipes (`pani_puri` has no timer metadata and is manual-timer only; no cooking durations were invented in UI code).
- [x] **P8.3** Build `CookingTimerController` and `CookingModeScreen` with one-step view, per-step timers, manual/custom timers and in-app finish alerts; unit and widget tests added.
- [x] **P8.4** Implement weekly meal planner models, repository, state methods and `MealPlannerScreen` / plan-meal sheet; tests cover add, replace, remove, week navigation and persistence.
- [x] **P8.5** Implement shopping list models, generator/merge/categorization, repository, state methods and `ShoppingListScreen`; tests cover combining, stable merge, manual items, checked-state preservation and rollback.
- [x] **P8.6** Implement heritage story model, builder, index/detail screens and details link with sample-content notice; tests cover all regions, unknown-region empty state and recipe links.
- [x] **P8.7** Implement share formatter, gateway, share sheet and clipboard fallback; tests cover formatting, sample note labelling, copy fallback and failure handling.
- [x] **P8.8** Wire Home quick actions, details actions, servings stepper and heritage card; existing five-tab navigation and prior widget expectations preserved.
- [x] **P8.9** Upgrade `DatabaseHelper` to schema version 2 with `meal_plan_entries`, `shopping_list_items`, `step_timers` column backfill and a tested v1 → v2 migration that preserves favourites.
- [x] **P8.10** Run `flutter analyze` — `No issues found!`.
- [x] **P8.11** Run full `flutter test` — `00:56 +217: All tests passed!` (122 pre-existing + 95 new tests in 6 new test files; 0 failures, 0 skipped).
- [x] **P8.12** Rebuild release web app and capture refreshed/new screenshots (`02`–`12`) in headless Chrome at 412×915 @2×.
- [x] **P8.13** Rebuild release APK and AAB, replace `apk/cookiva-1.0.0.apk` / `apk/cookiva-1.0.0.aab`, verify metadata, sizes, hashes and merged permissions (no `INTERNET`).
- [x] **P8.14** Append this Phase 8 record to `plan.md`; `CHANGELOG.md` and `NEXT_PROMPT.md` intentionally untouched.
- [!] **P8.15** On-device Android runtime verification (cold restart, share chooser, timers in real app lifecycle, native screenshots) — **blocked:** `adb devices` lists no device and `emulator -list-avds` lists no AVD. Substitutes: 217 automated tests plus release web build captures. No store-readiness is claimed.

### 7.3 Feature Decisions & Guardrails

- **Timer metadata:** suggested durations come only from `Recipe.stepTimers` (lower bound where an instruction gives a range, excluding long passive soaks/ferments); a step without metadata still offers manual presets and a custom timer.
- **Scaling safety:** the parser rejects mixed/attached fractions, prefixed or compound lines, and text-only quantities; scaling never rewrites the original recipe data, only the displayed lines.
- **Planner identity:** a plan entry is keyed by date (`YYYY-MM-DD`) + slot id, so planning the same recipe twice is a no-op while a different recipe replaces the slot; weeks always start Monday.
- **Shopping list merge:** auto item IDs are `auto:<autoKey>`; manual items use `manual:<sequence>:<timestamp>`. Regeneration rebuilds auto items and retains manual items untouched.
- **Heritage framing:** stories are explicitly illustrative curated sample content generated from bundled `culturalOrigin` text; no new historical claims or network content were introduced.
- **Offline sharing:** sharing is a local platform share/clipboard action; generated text contains no device identifiers, accounts, URLs or private data, and heritage text is labelled as sample content.

### 7.4 Data Model, Migration & Persistence

- `DatabaseHelper.databaseVersion` is now `2`.
- Fresh installs create `meal_plan_entries (plan_date, slot, recipe_id, PRIMARY KEY(plan_date, slot))`, `shopping_list_items (id, text, category, source, auto_key, is_checked, created_at)` and `recipes.step_timers TEXT NOT NULL DEFAULT '{}'`.
- v1 → v2 migration creates the planner/shopping tables with `IF NOT EXISTS`, adds `step_timers` if missing, backfills timers from bundled recipes where the column is empty, then re-runs idempotent catalogue seeding. Existing favourites and recipe rows are preserved; covered by a file-backed SQLite migration test.
- `PlannerRepository` has `SqlitePlannerRepository` (Android/iOS via `DatabaseHelper`) and `PreferencesPlannerRepository` (Web/desktop JSON fallback with keys `cookiva_meal_plan_v1` and `cookiva_shopping_list_v1`). `CookivaState` accepts an optional `plannerRepository` defaulting to `createDefaultPlannerRepository()`; planner data loads in its own `try/catch` so a planner failure never blocks the recipe library.
- Planner and shopping mutations update state optimistically, notify listeners, persist, and roll back on persistence failure (tested).

### 7.5 Dependency Changes

- Added `share_plus: ^13.3.1` (`pubspec.lock` resolved `share_plus 13.3.1`, `share_plus_platform_interface 7.2.0` and transitive platform helpers). Used only by `PlatformRecipeShareGateway` for the native/platform share sheet.
- Android manifest merge adds only `dev.fluttercommunity.plus.share.ShareFileProvider` and `SharePlusPendingIntent`; the merged release manifest still declares only `com.cookiva.app.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` and **no `INTERNET` permission**.
- No other runtime dependency was added.

### 7.6 Files Added / Updated in Phase 8

**New application files (`Source-Code/lib/`)**
- `models/ingredient_quantity.dart`, `models/meal_plan.dart`, `models/shopping_item.dart`, `models/heritage_story.dart`
- `core/utils/ingredient_scaler.dart`, `core/utils/shopping_list_generator.dart`
- `data/repositories/planner_repository.dart`, `data/sources/sample_heritage_stories.dart`
- `services/cooking_timer_controller.dart`, `services/recipe_share_formatter.dart`, `services/recipe_share_service.dart`
- `features/cooking/cooking_mode_screen.dart`
- `features/planner/meal_planner_screen.dart`, `features/planner/shopping_list_screen.dart`
- `features/heritage/heritage_stories_screen.dart`
- `features/recipes/share_recipe_sheet.dart`

**Modified application files (`Source-Code/lib/`)**
- `models/recipe.dart` — optional `stepTimers`, `timerMinutesForStep`, copyWith/JSON/map support
- `data/sources/sample_recipes.dart` — explicit step timer maps added to 26 recipes
- `core/database/database_helper.dart` — v2 schema/migration/backfill
- `services/cookiva_state.dart` — planner, shopping list and heritage state with optimistic persistence + rollback
- `features/recipes/recipe_details_screen.dart` — action row, heritage card, servings stepper, scaled ingredient display
- `features/home/home_screen.dart` — quick-action row

**Tests added (`Source-Code/test/`)**
- `ingredient_scaler_test.dart` (17 tests), `shopping_list_test.dart` (16), `planner_test.dart` (28), `share_test.dart` (11), `cooking_timer_test.dart` (12), `phase8_widget_test.dart` (11).

**Tooling, docs and artifacts**
- `Source-Code/tool/capture_screenshots.mjs` — added `phase8` capture flow driven by Flutter's semantics tree.
- `Source-Code/pubspec.yaml`, `Source-Code/pubspec.lock` — `share_plus` dependency.
- `assets/screenshots/02-home.png` … `06-settings.png` refreshed and `07-cooking-mode.png` … `12-share-recipe.png` added (01-splash retained from the earlier build; splash is unchanged).
- `apk/cookiva-1.0.0.apk`, `apk/cookiva-1.0.0.aab` replaced with Phase 8 release builds.
- `plan.md` — this appended section. `CHANGELOG.md` and `NEXT_PROMPT.md` untouched; no git operations performed.

### 7.7 Verification Results (2026-12-18)

| Check | Command | Result |
| :--- | :--- | :--- |
| Static analysis | `flutter analyze` | `No issues found! (ran in 53.4s)` |
| Automated tests | `flutter test` | `00:56 +217: All tests passed!` (122 prior + 95 new; 0 failed, 0 skipped) |
| Release web build | `flutter build web --release` | `√ Built build\web` (136.7s) |
| Release APK | `flutter build apk --release` | `√ Built build\app\outputs\flutter-apk\app-release.apk (54.6MB)` |
| Release AAB | `flutter build appbundle --release` | `√ Built build\app\outputs\bundle\release\app-release.aab (54.1MB)` |
| APK metadata | `aapt2 dump badging apk/cookiva-1.0.0.apk` | `package: name='com.cookiva.app' versionCode='1' versionName='1.0.0'`, `minSdkVersion:'24'`, `targetSdkVersion:'36'`, `application-label:'Cookiva'`, native code `arm64-v8a`, `armeabi-v7a`, `x86_64` |
| APK permissions | `aapt2 dump permissions apk/cookiva-1.0.0.apk` | Only `com.cookiva.app.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`; **no `INTERNET` permission** |
| Merged manifest | `build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml` | `ShareFileProvider` + `SharePlusPendingIntent`; only the same single permission; no `INTERNET` |
| APK signature | `apksigner verify --print-certs apk/cookiva-1.0.0.apk` | `CN=Android Debug` (`C=US, O=Android`), SHA-256 `7c7fe450a105bc3a37adc1a739279b13e6c8b03d8b4ac2251d428f6b7595821a` — debug keystore, not production |
| AAB contents | Zip inspection | 426 entries; `base/lib/{arm64-v8a,armeabi-v7a,x86_64}/{libapp.so,libflutter.so}` and `BUNDLE-METADATA/.../libapp.so.sym`, `libflutter.so.sym` present for each ABI |
| Android devices | `adb devices` / `emulator -list-avds` | No devices attached; no AVDs listed |

### 7.8 Phase 8 Release Artifacts

| Artifact | Size (bytes) | Size (MiB) | SHA-256 |
| :--- | ---: | ---: | :--- |
| `apk/cookiva-1.0.0.apk` | 57,296,152 | 54.64 | `9C7FD5FAB423C980883A0306214633C483A3633DC089BEF4D09D7C207899ECF3` |
| `apk/cookiva-1.0.0.aab` | 56,777,136 | 54.15 | `49B97592D2085385F03B7BD907E75DEBA86346B9F0AFEEE2062ED30C7DD7A9FE` |

### 7.9 Screenshots (`assets/screenshots/`)

| File | Content | Source |
| :--- | :--- | :--- |
| `01-splash.png` | Cookiva splash branding (unchanged screen; retained from earlier release web build) | Release web build, headless Chrome 412×915 @2× |
| `02-home.png` | Home with search, new quick-action row (Meal planner, Shopping list, Heritage stories), featured Masala Dosa, categories | Current release web build, same capture setup |
| `03-explore.png` | Explore grid with filters/sort | Current release web build |
| `04-recipe-details.png` | Butter Chicken details with new Start cooking / Plan meal / Share actions and Cultural roots card | Current release web build |
| `05-favourites.png` | Favourites with saved Butter Chicken | Current release web build |
| `06-settings.png` | Settings theme/offline/about sections | Current release web build |
| `07-cooking-mode.png` | Guided Cooking Mode: Masala Dosa Step 5 of 8, suggested 3 min timer running at `02:59`, Pause/Reset/Change timer and ingredients accordion | Current release web build (phase8 flow) |
| `08-meal-planner.png` | Weekly planner 14–20 Dec 2026, Friday 18 Dec selected, Masala Dosa in Dinner, `1 meal planned this week` and Open shopping list | Same |
| `09-shopping-list.png` | Auto-generated shopping list: `14 to buy • 0 checked`, manual add field, grouped aisles and items | Same |
| `10-heritage-stories.png` | Heritage stories index with illustrative-sample notice and regional cards | Same |
| `11-heritage-story.png` | Delhi — Heritage & story with chapter notes, sample notice and recipe links | Same |
| `12-share-recipe.png` | Share recipe sheet for Masala Dosa with text preview, sample-content/privacy note, Copy text and Share buttons | Same |

> Screenshot caveat: there is still no Android AVD/device, so 02–12 were captured from the Phase 8 release web build in headless Chrome at 412×915 @2× using the extended `tool/capture_screenshots.mjs`; 01-splash was retained from the earlier build because the splash screen did not change and headless capture recorded blank pre-paint frames.

### 7.10 Known Limitations & Open Items

- **No Android runtime/device validation or native screenshots:** `adb devices` is empty and no AVD exists; on-device share chooser, lifecycle/timer behaviour, cold restart and physical-device layout checks remain unverified.
- **Timers are foreground-only by design:** timers tick while Cooking Mode is open and alert in-app; they do not run in the background, wake the screen or post notifications, and leaving the screen disposes them.
- **Share platform behaviour:** on Web/desktop the native share sheet depends on browser/platform support; `Copy text` is the verified fallback. Actual Android share-sheet invocation is untested on a device.
- **Conservative parsing:** scaling and shopping-list merging intentionally skip ambiguous/compound/mixed lines rather than guess; some lines remain separate. `pani_puri` has no suggested timers (`26/27` recipes carry metadata).
- **Heritage content scope:** stories are illustrative curated sample notes derived from bundled recipes only, not complete cultural histories.
- **Signing/store readiness:** both `apk/cookiva-1.0.0.apk` and `apk/cookiva-1.0.0.aab` are signed with the Android Debug certificate (`CN=Android Debug`); no production signing key, Play Console listing, or store-readiness claim was created.
- **Git/CHANGELOG:** workspace remains without `.git`; no commits, pushes or `CHANGELOG.md` edits were made.
