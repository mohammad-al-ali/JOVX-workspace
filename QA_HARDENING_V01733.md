# JOVX Member — QA Hardening v0.17.34+1734

## Scope
This RC hardens the complete Visual Identity V3 Member build after the v0.17.32 static audit.

## Fixed
- Synchronized `pubspec.yaml`, `JovxConfig`, `JovxBuildInfo`, Preinstall Gate and Release Gate to `0.17.34+1734`.
- Updated stale release/diagnostics/identity tests that were still pinned to `0.16.70` or older Home contracts.
- Updated Home V3 tests to the current value hero, nearby discovery, daily reward and spotlight hierarchy.
- Updated notification routing tests to the current `requestJovxShellTab` architecture instead of the removed legacy shell command.
- Updated onboarding typography tests to the centralized `JovxTypography` contract instead of removed `GoogleFonts` calls.
- Removed dead Home market/mission/points private helpers that were no longer called and could trigger fatal analyzer diagnostics.
- Removed confirmed unused private helpers from Family and Partners screens.
- Removed the old bundled `jovx_logo_gold.png` asset and the unused `assets/home_v2/` bundle entry.
- Tightened `PREINSTALL_GATE_WINDOWS.ps1` to use `flutter analyze --fatal-infos --fatal-warnings` and require generated `pubspec.lock`.
- Added explicit version synchronization checks to both Windows gates.
- Added `qa_hardening_v01733_test.dart` regression coverage.

## Static validation completed in this environment
- Dart delimiter/string/comment balance: PASS across 212 Dart files.
- JSON/XML/YAML parsing: PASS.
- Static asset references: PASS; no missing literal asset references.
- Confirmed unused private-function heuristic: PASS; no remaining one-reference private helpers.
- Legacy live identity scan: PASS; no live `jovx_logo_gold`, `assets/home_v2/`, `0.17.29+1729`, or `0.17.32+1732` references in production/gate sources.
- Security text scan in Dart: PASS; no cleartext HTTP URLs, private-key blocks, or JWT-like embedded secrets detected.
- Static file-contract test assertions evaluated: 195 checks, 0 known mismatches.
- Firebase Android package client: `com.jovx.app` present and not using the known legacy mobile SDK app id.
- Android release config: compileSdk/targetSdk 36, release signing config only, no debug signing fallback.

## Environment-limited checks still required on the release machine
This environment does not contain Flutter/Dart/PowerShell, so the following are intentionally enforced by the included gates instead of being falsely claimed as executed here:

1. `flutter pub get` (generates `pubspec.lock`)
2. `flutter analyze --fatal-infos --fatal-warnings`
3. `flutter test`
4. `flutter build apk --profile`
5. Release gate: `flutter build appbundle --release` + `jarsigner -verify`

Run `PREINSTALL_GATE_WINDOWS.ps1` first. Run `RELEASE_GATE_WINDOWS.ps1` only when production signing is configured.

## Typography note
The V3 typography contract keeps IBM Plex Sans Arabic as the approved family name with platform Arabic fallbacks. No font binary is bundled in this RC; therefore the exact IBM Plex rendering is not guaranteed until a licensed/approved font asset is integrated on the release source tree.
