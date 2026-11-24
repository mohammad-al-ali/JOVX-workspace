# JOVX Member v0.16.49 — Current Syrian Pound Currency Migration RC

Base: `JOVX-Flutter-v0.16.48-Family-Wallet-Primary-Rewards-RC`

## Currency contract
- Historical/backend financial rows are NOT rewritten.
- 100 existing integer storage units = 1 current Syrian pound.
- Existing integer storage therefore becomes exact minor-unit storage (qirsh) with no loss of precision.
- UI display divides monetary storage values by 100.
- Human monetary input in Partner Mode is converted back to integer storage units by multiplying by 100.
- Points, quantities, percentages, inventory and other non-currency counters are never scaled.

## Member / Partner UI covered
- Home savings and membership value.
- Savings history and summaries.
- Points SYP value and earning/redemption rules.
- Partner offers and details.
- Store catalog, product details, cart, checkout and orders through the shared store money formatter.
- Account, card, profile and family-wallet savings.
- Partner transaction amount entry and receipt/quote values.
- Partner product editor price entry.
- Smart Merchant draft review price entry/display.
- Courier delivery fees and COD totals.
- Market Pulse now reads the backend's current-SYP fields, with safe legacy fallback /100.

## Backend already live for this RC
- `currency_redenomination_display_contract_v1`: 100 storage units = 1 current SYP; no historical row rewrite.
- `notification-automation` v3: future savings notifications display current SYP.
- `smart-merchant-import` v12: AI/menu/image prices are interpreted as current SYP and converted to storage minor units.
- Existing Family Wallet / Primary-only rewards logic remains intact.

## Safety
- Points economy settings remain unchanged internally (`1000` storage units to earn a point = `10` current SYP; `10` storage units redemption value = `0.10` current SYP).
- No catalog price, transaction, savings ledger, points ledger, order, delivery, or historical financial row was divided or rewritten.

## Validation in this environment
- Static delimiter/import checks passed for the modified Dart files.
- Currency contract tests were added under `test/jovx_currency_test.dart`.
- Flutter/Dart SDK is not installed in this execution environment, so `flutter analyze`, `flutter test`, and Android build were not run here.
