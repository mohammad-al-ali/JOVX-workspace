# JOVX Admin v0.12.10+131 — Delivery/Grocery Final Polish

## Grocery
- Added a dedicated control card for **Dukan al-Hara pickup point**.
- Admin can edit pickup name, phone, city, area, street, latitude and longitude.
- Pickup data is stored under `grocery_stores.metadata.pickup_address` while preserving existing metadata such as `test_mode`.
- Store city/area are synchronized with the pickup configuration.
- Added backend action `set_pickup_address` to `admin-grocery` v2 with JWT + admin-role enforcement and coordinate validation.
- Reworked grocery product cards to remove the narrow `ListTile.trailing` layout that could overflow on small screens / larger text scale.

## Delivery Control Center
- Added operational-readiness indicators for active zones, linked couriers, and Dukan al-Hara pickup GPS readiness.
- Added delivery-job filters: Active, Needs attention, Completed, All.
- Active trips are the default view to reduce operational clutter.
- Delivery screen now refreshes grocery readiness along with dispatch/ops snapshots.

## Backend
- `admin-grocery` upgraded from v1 to v2.
- No new public database functions were introduced.
- Existing project security-advisor warnings remain pre-existing and were not expanded by this change.

## Known launch input still required
The real physical pickup address/GPS for Dukan al-Hara is intentionally not invented. It must be entered from Admin → Dukan al-Hara → Overview before live field delivery.

## Validation
- ZIP/source integrity checks completed.
- Flutter/Dart SDK is not installed in the assistant runtime, so `flutter analyze`, `flutter test`, and APK build must be run on the user's Flutter workstation.
