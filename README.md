# Cookiva – Recipes. Roots. Stories.

Cookiva is an offline-first **Culture & Heritage** recipe discovery app built with Flutter (Material 3, light & dark themes). It is aimed at home cooks and culture enthusiasts who want to explore traditional Indian dishes, their regional roots and the stories behind them — with no account, no ads and no internet permission required.

> **Sample data notice:** Cookiva ships with a small, curated sample collection of **27 recipes** across **9 categories** and **14 regions**, bundled locally with original illustrated dish artwork. It is a demonstration dataset for cultural exploration, not an authoritative historical archive.

## Highlights

- **Splash → Home** with warm cream / terracotta Material 3 branding.
- **Home:** greeting, live search, featured carousel, explore-by-category, regional collections, popular & recently added sections.
- **Explore:** search, category / region / diet filter chips, sort selector (featured, popular, quickest, name), empty state.
- **Categories:** data-driven grid for Breakfast, Lunch, Dinner, Snacks, Traditional Sweets, Festival Foods, Vegetarian, Non-Vegetarian and Regional Specialties.
- **Recipe details:** hero artwork, tags, cultural-origin card, prep / cook / servings stats, checkable ingredients, numbered method, cooking tips, persistent favourite toggle.
- **Favourites:** saved recipes grid with remove action, clear-all confirmation and a friendly empty state.
- **Settings:** Light / Dark / System theme, offline & privacy info, about sheet, app version, clear favourites.
- **100% offline:** recipes seed into local SQLite (`sqflite`) on Android; favourites and theme are stored on-device. On Web/desktop a `SharedPreferences` fallback repository is used. No network calls, no `INTERNET` permission.

## Repository layout

| Path | Purpose |
| :--- | :--- |
| `Source-Code/` | Flutter project (Android + Web). Run all `flutter` commands here. |
| `Source-Code/lib/` | App code: `core/`, `models/`, `data/`, `services/`, `widgets/`, `features/`. |
| `Source-Code/test/` | Unit & widget tests (models, query logic, repositories, controllers, state, screens). |
| `Source-Code/tool/` | `generate_assets.py` (offline artwork generator) and `capture_screenshots.mjs` (headless-Chrome CDP capture). |
| `assets/screenshots/` | `01-splash.png` … `06-settings.png`. |
| `apk/` | Release artifacts `cookiva-1.0.0.apk` and `cookiva-1.0.0.aab`. |
| `plan.md` | Development plan, decisions, task tracker and verification results. |
| `setup/`, `PROMPT.md` | College template scaffolding and agent rules. |

## Run & verify

```powershell
cd Source-Code
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port=8080   # quick preview
flutter run                             # Android device / emulator
```

## Release builds

```powershell
cd Source-Code
flutter build apk --release        # -> build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle --release  # -> build/app/outputs/bundle/release/app-release.aab
```

- **Application ID / namespace:** `com.cookiva.app`
- **Version:** `1.0.0` (build `1`)
- Release builds are signed with the Flutter debug keystore — configure a production keystore before publishing to Google Play.
- The project ships no native C/C++ code and does not require the Android NDK.

## Screenshots

| Splash | Home | Explore |
| :---: | :---: | :---: |
| ![Splash](assets/screenshots/01-splash.png) | ![Home](assets/screenshots/02-home.png) | ![Explore](assets/screenshots/03-explore.png) |

| Recipe details | Favourites | Settings |
| :---: | :---: | :---: |
| ![Recipe details](assets/screenshots/04-recipe-details.png) | ![Favourites](assets/screenshots/05-favourites.png) | ![Settings](assets/screenshots/06-settings.png) |
