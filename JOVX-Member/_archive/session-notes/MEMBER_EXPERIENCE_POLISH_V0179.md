# JOVX Member v0.17.9 — Member Experience Polish RC

Baseline: `JOVX-Flutter-v0.17.8-PreInstall-Readiness-RC.zip` (`0.17.8+1708`)

Target: `0.17.9+1709`

## Scope

Release-polish pass focused on data consistency, shared presentation rules, Home/Partners/Store/My Card/Account refinement, loading states, image caching, responsive/RTL protection, and navigation polish. No Firebase, Android package identity, backend migration, backend snapshot, authentication contract, Admin/Delivery contract, or Production Hold change is part of this RC.

## P0 — Data consistency

- Centralized member savings reads in `JovxController` with separate `personalSavings`, `familySavings`, and `memberSavings` semantics.
- Added savings snapshot freshness/in-flight de-duplication and retained the last trustworthy snapshot when refresh fails.
- Centralized authoritative points balance handoff.
- Derived membership days remaining from the real expiry timestamp when available.
- Added centralized membership presentation states: ACTIVE, EXPIRING_SOON, EXPIRED, SUSPENDED, INACTIVE.
- Preserved the backend/public Member ID convention and normalized presentation only (`JVX-######`).
- Corrected family presentation so `family_slots` is treated as capacity; real household size is used when the savings snapshot provides it.
- Standardized savings/money formatting through `JovxCurrency`. The active redenomination contract remains unchanged: 100 stored ledger units = 1.00 current SYP.
- Added a central plain-number formatter for points/counts.

## Design system / navigation

- Added shared component metrics for border widths, button heights, card padding, bottom-nav height/icon/label sizes, and touch targets.
- Expanded shared typography levels for display/headings/body-small/numeric presentation.
- Unified bottom navigation dimensions and motion while preserving the existing IndexedStack/lazy-tab architecture.
- Kept route de-duplication behavior; no new tab route stacking was introduced.

## Home

- Unified savings/points sources with P0 data rules.
- Protected the family-savings hero against large numbers and overflow.
- Balanced monthly savings/points metric presentation.
- Refined notification badge sizing.
- Added clear Scratch & Win presentation states with busy/double-tap protection and lightweight feedback.
- Stabilized personal-assistant layout across Nasef/Abu Watan, capped message layout, and kept Admin message priority.
- Rebalanced lower-page spacing without inserting fake filler content.

## Partners

- Reduced vertical density above results.
- Unified Map/Sort/Filter control sizing and surfaced active sort/filter state.
- Preserved filters/category for map results.
- Kept two-column discovery behavior while improving responsive card sizing.
- Standardized cover behavior and constrained long partner names.
- Hid negative-value `0 operations` presentation.
- Improved location denied/disabled error states and actions.

## Store / orders

- Reduced duplicate Store branding and tightened hero content.
- Reworked empty-store presentation so empty numeric counts are not emphasized or duplicated.
- Kept Dukkan Al-Hara and Store concepts distinct.
- Made the visual `Experimental` badge configurable; default remains enabled and does not lift backend Production Hold.
- Added compact active-order status behavior without adding a new request on every store visit.

## My Card / Account / onboarding / assistant

- Unified savings, points, membership days/status, family, and Member ID presentation.
- Kept the existing rotating/temporary QR mechanism and did not change QR backend contracts.
- Compressed Account identity presentation and moved avatar actions into a camera/image bottom sheet.
- Preserved onboarding structure while tightening text/layout stability.
- Assistant selection CTA now reflects the selected assistant; stored selection continues to affect Home and remains changeable from Account.

## Loading / images / performance

- Expanded skeleton states across major member surfaces instead of blank screens/global spinners.
- Removed direct `Image.network` / `NetworkImage` usage from `lib/`; network images now go through the existing JOVX disk/memory cache widget, including partner-mode secondary surfaces.
- Preserved existing SWR/lazy-loading and request de-duplication behavior rather than introducing a new state architecture.

## Tests added

- `test/member_release_polish_p0_test.dart`
  - currency contract
  - Member ID normalization
  - expiry-derived remaining days
  - membership states
  - protection against contradictory server `days_remaining` when expiry is available
- `test/member_release_polish_layout_test.dart`
  - large Home savings values on narrow layout
  - bottom navigation on narrow RTL
  - bottom navigation in LTR

## Validation status in this environment

Completed static release audit:

- 195 Dart files scanned.
- 0 unbalanced delimiters.
- 0 missing relative imports.
- 0 missing local `package:jovx_flutter_clean` imports.
- 0 duplicate imports.
- 0 direct `Image.network` / `NetworkImage` calls in `lib/`.
- No manual currency `/100` conversion remains in member money paths outside the centralized currency contract.
- `android/`, `backend_migrations/`, and `backend_snapshots/` remain unchanged from v0.17.8 baseline.
- No build directory, `.dart_tool`, APK/AAB/archive, keystore, key.properties, `.env`, or temporary log file is included in the project tree before packaging.

Flutter and Dart executables are not installed in the current execution environment. Therefore `flutter analyze`, `flutter test`, APK/profile build, emulator/device testing, and the full 35-step runtime regression matrix have NOT been claimed as passed. Run `PREINSTALL_GATE_WINDOWS.ps1` with Flutter 3.47+ / Dart 3.12+ before promoting this RC beyond validation-candidate status.
