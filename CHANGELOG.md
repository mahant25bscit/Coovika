# Changelog

All notable commit-by-commit progressions for this project are documented in this file (most recent first).

---

## [8182e5a] - 2026-12-31 12:35:07 IST

- **Progression**: `c7cfaae` --> `4648980` --> `8182e5a`
- **Old Commit Hash**: `c7cfaae` (changelog commit: `4648980`)
- **New Commit Hash**: `8182e5a`
- **Timestamp (IST)**: `2026-12-31 12:35:07 IST`
- **Commit Message**: `feat(ui): add reusable Coovika components`

### Progression Summary
Completed the interrupted Coovika implementation checkpoint, replacing the rainwater template with the Coovika app shell, package identity, routes and feature folders. Added the heritage-inspired light and dark Material 3 themes, home, menu, cart and profile destinations, and a four-tab navigation shell. Added reusable buttons, recipe cards, category chips, section headers, search fields, image containers, loading, empty and error states, plus focused widget tests.

### Keylogger Report
The newest keylogger log was handled by metadata only and its contents were not read or reconstructed. The latest log is setup/keylogger/Windows/logs/2026-12-31__11-15-25.log and remains outside Git under the root log ignore rule. No keylogger data was staged or included in the changelog commit.

---

## [c7cfaae] - 2026-12-31 11:34:55 IST

- **Progression**: `9942621` --> `c7cfaae`
- **Old Commit Hash**: `9942621`
- **New Commit Hash**: `c7cfaae`
- **Timestamp (IST)**: `2026-12-31 11:34:55 IST`
- **Commit Message**: `chore: harden root gitignore and sync flutter lockfile`

### Progression Summary
Hardened the repository-root .gitignore so whole-root pushes stay clean: it now ignores keylogger *.log captures, Flutter/Dart build and cache folders, Android local.properties and signing secrets, and APK/AAB build artifacts.
The active session log setup/keylogger/Windows/logs/2026-12-31__11-15-25.log is now ignored, so a root-level git add can no longer stage raw keystroke data; build outputs and machine config were already ignored inside Source-Code.
Synced Source-Code/pubspec.lock after flutter pub get, adding the flutter_launcher_icons packages and aligning transitive versions with pubspec.yaml; no application feature code changed.
The existing app was verified after the dependency sync with flutter analyze (No issues found) and flutter test (All tests passed, 1 test).

### Keylogger Report
Per the selected privacy setting, the newest keylogger log was handled by metadata only and its contents were not read, printed, or reconstructed.
Newest file: setup/keylogger/Windows/logs/2026-12-31__11-15-25.log (663 bytes, last modified 2026-12-31 11:31:04 IST); its size changed slightly between checks, consistent with an active local capture.
The file remains untracked and is now covered by the new root *.log rule, so no keystroke data was staged or committed; the only tracked file in that logs folder remains the pre-existing logs/log.txt placeholder.
Keylogger BUILT/RUNNING/LOGGING status will be checked with setup/keylogger/Windows/check.ps1 at the final release step.

---

## [a2b4a70] - 2026-12-10 23:51:22 IST

- **Progression**: `a46535e` --> `57bde24` --> `a2b4a70`
- **Old Commit Hash**: `a46535e`
- **New Commit Hash**: `a2b4a70`
- **Timestamp (IST)**: `2026-12-10 23:51:22 IST`
- **Commit Message**: `chore(template): single-copy agent layout and 5-step build prompt`

### Progression Summary
Removed the duplicate root .agents/, keylogger/ and .opencode/commands copies so setup/ is the single home for the agent.
Added a root opencode.json that registers the nested skill, loads setup/AGENTS.md and defines /commit from setup/COMMIT_COMMAND.md.
Renamed the app folder SRC/ to Source-Code/ and rewrote PROMPT.md as a five-step build plan with commit checkpoints, screenshots, APK and AAB output.
Deleted the 53.63 MB apk/app-release.apk artifact and repointed setup docs, SKILL.md and update_changelog.py to setup/ paths.

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-10__22-20-26.log (6.8 KB) covers this session in VS Code on application-02.
It records the OpenCode chat asking which files matter, the request to stop duplicating the agent, and the SRC to Source-Code rename.
It also shows edits to PROMPT.md, README.md and COMMIT_COMMAND.md, plus typing /commit.
A newer log, 2026-12-10__23-00-00.log, is empty, and no root keylogger/ logs exist because that folder was removed.

---

## [a46535e] - 2026-12-10 22:34:40 IST

- **Progression**: `None (Initial Commit)` --> `a46535e`
- **Old Commit Hash**: `None (Initial Commit)`
- **New Commit Hash**: `a46535e`
- **Timestamp (IST)**: `2026-12-10 22:34:40 IST`
- **Commit Message**: `first commit on the opencode`

### Progression Summary
Added the commit-progression-changelog-builder skill and the /commit slash command.
Documented the mandatory two-commit changelog workflow in AGENTS.md and PROMPT.md.
Promoted the keylogger to keylogger/ with logs/.gitkeep tracked and binaries/logs ignored.
Captured the initial project template (docs, assets, APK) in the repository's first commit.

### Keylogger Report
keylogger/Windows/logs/ contains only .gitkeep; no promoted-keylogger .log exists for this session.
The active keylogger is klog_main.exe (pid 11636) running from setup/keylogger/Windows/, writing to setup logs.
Its newest log, 2026-12-10__22-20-26.log, records the VS Code edits and git add/commit typing behind this commit.
No root-path keylog matched this commit; start the promoted keylogger/Windows copy to populate that folder.

---
