# JOVX Member v0.16.98 — Grocery Member Test MVP

Static release validation performed in the ChatGPT working environment.

## Added
- Entry card for "دكان الحارة" inside JOVX Store.
- Grocery catalog with search, categories, stock-aware quantities, weight steps, member pricing and local cart.
- Grocery checkout with substitution policy, saved-address reuse/manual address entry and cash-on-delivery order creation.
- Grocery order tracking with status, actual/estimated quantities and pending substitution accept/reject actions.
- Test-only visual labels to make the unfinished grocery experience unmistakable.

## Backend test state
- `dukan_al_hara` enabled with `active=true`, `accepts_orders=true` and `metadata.test_mode=true` for this controlled test.
- Test products previously seeded in the grocery inventory remain available for the test.

## Validation
- `pubspec.yaml`: `0.16.98+1698`.
- Structural delimiter scan passed for changed Dart files.
- ZIP integrity check required after packaging.
- Flutter/Dart SDK is not installed in this environment, so no claim is made for `flutter analyze`, APK build, or device runtime validation.
