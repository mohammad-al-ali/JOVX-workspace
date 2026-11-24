# JOVX Member 0.17.54+1754 — Store Catalog Hotfix RC

## Scope

- Render Store prices, member prices, and Store savings as whole Syrian pounds.
- Revalidate the catalog silently whenever the Store screen opens so newly
  published product media replaces a cached image-less snapshot.
- Preserve membership/savings ledger redenomination behavior outside Store.
- Preserve database, API, checkout, order, authentication, points, partner,
  delivery, and Supabase security contracts.

## Regression example

- Public price: `240000` -> `240,000 ل.س`
- Member price: `204000` -> `204,000 ل.س`
- Member saving: `36000` -> `36,000 ل.س`
- `primaryImage` / `primaryThumb` remain sourced from `store-catalog`.

## Validation boundary

The source includes focused Dart tests for the price and media mapping
contracts. Flutter/Dart/Android SDKs were unavailable in the preparation
environment, so analyze, Flutter tests, APK build, and physical-device UAT
remain required before promotion from RC.
