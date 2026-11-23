# JOVX Admin Delivery Ops v0.6.0 RC

Base: JOVX-Admin-Flutter-v0.5.1-Multi-Prize-Builder-RC

## Included
- New `التوصيل` operations tab for super_admin/admin/partner_ops/finance.
- JOVX Delivery visual language aligned to the existing forest/gold Admin design tokens.
- Summary for fulfillments, active delivery jobs, and couriers.
- Recent fulfillment visibility through `admin-delivery-ops`.

## Packaging cleanup
The previous official archive contained two parallel Flutter project copies. This RC contains one canonical project root only to eliminate accidental builds from a stale duplicate.

## Validation status
- Static source/import audit completed.
- Flutter SDK is not available in the current execution environment, so `flutter analyze` and device build are still required before promotion to Official.
