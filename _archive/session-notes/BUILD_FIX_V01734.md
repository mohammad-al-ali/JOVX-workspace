# JOVX Member — Build Fix v0.17.34+1734

## Fixed compile blockers
- Restored `catalog_repository.dart` import in Home V3 for `PartnerSummary`.
- Restored `store_controller.dart` import in Home V3 for `JovxStoreController`.
- Added stable `JovxShadows.soft` -> `card` and `JovxShadows.premium` -> `hero` aliases used by V3 chrome.
- Added regression tests covering the exact compile contracts.
- Synchronized app/gate/test version metadata and escaped gate regex checks to `0.17.34+1734`.

## Validation available in this environment
- Source/token reference audit.
- Import path existence audit.
- Dart delimiter balance audit.
- Archive CRC and SHA-256.

## Validation still required on Flutter machine
Run `flutter pub get`, `flutter analyze`, `flutter test`, then `flutter build apk --debug`.
