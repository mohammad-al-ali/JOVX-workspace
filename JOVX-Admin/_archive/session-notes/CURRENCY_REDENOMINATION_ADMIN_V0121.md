# JOVX Admin v0.12.1 — Current Syrian Pound Currency Migration RC

Base archive: `JOVX-Admin-Flutter-v0.12.0-Daily-Rewards-Control-Official.zip`

## Currency contract
- Backend financial rows remain in their existing integer storage units.
- 100 storage units = 1 current Syrian pound.
- Admin monetary displays use current SYP.
- Admin human monetary inputs accept current SYP (including up to two decimals) and convert to storage units before API calls.
- Arabic/Persian digits and `.`, `٫`, and decimal-comma input are supported.

## Admin surfaces covered
- Dashboard, transactions, members and store monetary output through the central `money()` formatter.
- Points economy: SYP-per-point and redemption value now display/input current SYP without changing the underlying economy.
- Delivery zones: customer fee, courier earning, minimum order and free-delivery threshold.
- Courier settlement financial adjustments.
- Partner offer minimum bill.
- JOVX product list/member prices and delivery fee.
- Ad agreed SYP price input.

## Safety
- Points/counts/stock/quantities/percentages are not scaled.
- Existing backend storage and historical data are not rewritten.
- Internal Admin version metadata was aligned to `0.12.1+121` from the stale version value in the v0.12.0 source archive.

## Validation in this environment
- Static delimiter/import checks passed for the modified Dart files.
- Currency contract tests were added under `test/admin_currency_utils_test.dart`.
- Flutter/Dart SDK is not installed in this execution environment, so `flutter analyze`, `flutter test`, and platform builds were not run here.
