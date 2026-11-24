# JOVX Member v0.17.52 — Account Loading Recovery — RC

Date: 2026-09-07
Source baseline: JOVX-Member-v0.17.50-Ads-Cache-Hardening-RC.zip
Version: 0.17.52+1752
Status: Source-only release candidate; not Official, not device-certified.

## Scope and findings
The Home avatar already routes to ProfileScreen. When a signed-in member snapshot is absent, ProfileScreen previously displayed an unconditional skeleton. The shared controller suppressed both bootstrap and member-me failures, leaving the screen with no error or recovery action. The exact reason the user's live requests fail has not yet been established.

## Changes
- Profile requests missing member data on entry and reuses any in-flight request.
- The first frame retains a loading skeleton instead of briefly showing an error.
- A failed request displays a recoverable account state, a retry button, a back action, and a sanitized diagnostic code.
- Member loading now has an explicit 60-second overall deadline. Underlying HTTP timeouts and the existing bootstrap-to-member-me fallback are preserved.
- The controller publishes loading, success and failure changes to its listeners; retries clear old errors.
- Request epochs, session generation and member identity prevent stale requests from publishing data after account changes or logout. Late responses after a timeout cannot publish a member snapshot.
- A failed load keeps the existing authenticated session and last valid member snapshot. No new cache deletion, automatic logout, or account-data reset was introduced.
- Existing account, rewards, family, savings, product, delivery and authentication contracts remain unchanged.
- Version metadata and Windows launch/release checks are synchronized to 0.17.52+1752. Two inherited checks still targeting 0.17.49 were corrected.

## Files changed
PREINSTALL_GATE_WINDOWS.ps1
RELEASE_GATE_WINDOWS.ps1
START_JOVX.ps1
lib/core/app/jovx_controller.dart
lib/core/config/jovx_config.dart
lib/core/diagnostics/jovx_build_info.dart
lib/features/profile/presentation/profile_screen.dart
pubspec.yaml

## Added QA files
QA_ACCOUNT_LOADING_WINDOWS.ps1
test/member_profile_loading_recovery_test.dart

Eight automated test cases are included for endpoint failures, fallback recovery, concurrent requests, account-switch isolation, logout isolation, bounded timeout, widget retry, and guest parity. They use fake sessions/repositories; no real credentials or network requests are required.

## Verification and limitations
Static scope, source structure, recovery-state checks, metadata consistency and balanced-delimiter checks passed. The archive integrity check passed. Flutter/Dart SDK and Android SDK are not installed in the execution environment, so flutter analyze, flutter test, Android builds, real-device testing and authenticated live API tests were NOT run. The included test cases are not claimed to have passed. This is not a certified APK or production release.

The previous pilot API report also marks end-to-end testing incomplete; it does not establish the live cause of this specific account failure. No production API, database, migration or operational setting was changed.

## Important version lineage
This RC is deliberately derived from the user's installed v0.17.50, as authorized. It is not a merge of v0.17.51 Product Card Layout Fix, and does not contain that separate product-card change. Do not replace an Official baseline or promote this RC to Official until the relevant product fixes are merged and the test gates pass.

## Windows verification
1. Extract the ZIP to a short path such as C:\JOVX1752.
2. Open PowerShell in the extracted project folder.
3. Run: powershell -ExecutionPolicy Bypass -File .\QA_ACCOUNT_LOADING_WINDOWS.ps1
4. Only after the analyzer and tests pass, run START_JOVX.ps1 to install/debug on the connected Android device.
5. Open the account. Verify loading ends in real account data or a recoverable error; retry with the network restored. Test both an existing valid session and a fresh login.
6. If the error persists, provide its diagnostic code and the debug request status for member-home-bootstrap and member-me. Never share access tokens, refresh tokens, PINs or private keys.
7. Recheck product-card layout and the complete ordering/delivery flow before any future Official promotion.

No action in this package is intended to deploy backend code, clear production data, or change financial state.
