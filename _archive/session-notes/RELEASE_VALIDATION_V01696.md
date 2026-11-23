# RELEASE VALIDATION — v0.16.96 Grocery Foundation Inventory RC

## Base
Built from `JOVX-Flutter-v0.16.95-Home-Scratch-Compact-Polish-RC`.

## Version
`0.16.96+1696`

## Flutter scope
No member-facing grocery functionality is enabled yet. Existing JOVX Home/store behavior is preserved.

## Backend status
Two live Supabase migrations were successfully applied:
- `grocery_foundation_inventory_v1`
- `grocery_foundation_hardening_v1`

The grocery store is seeded closed (`active=false`, `accepts_orders=false`).

## Database validation
- Grocery schema objects created successfully.
- Eight initial categories seeded successfully.
- RLS policies present on the new grocery business tables.
- Missing-FK-index advisor findings introduced by the first migration were addressed by the hardening migration.
- Live inventory smoke test passed inside a transaction and was rolled back.

## Security advisor note
The inventory/pricing RPCs are intentionally callable by authenticated clients but each performs explicit server-side grocery-role authorization. They remain SECURITY DEFINER so authorized operations can mutate protected ledger/stock tables without granting direct table writes.

## Build status
Flutter/Dart SDK is unavailable in the execution environment, so APK compilation is not claimed. This package remains RC until a device build/run passes.
