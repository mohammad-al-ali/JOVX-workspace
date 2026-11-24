# JOVX Delivery Foundation v0.10.0 RC

Base: JOVX-Flutter-v0.9.9-Rewards-Stability-Fix-RC

## Included
- Additive member fulfillment models and repository.
- Member Orders integrates fulfillment state without breaking classic Store Orders if the delivery endpoint is unavailable.
- Partner Orders reads fulfillment/provider state through a separate endpoint.
- Existing Store Order/Suborder state machine remains the source of commercial order truth.
- No courier assignment UI, live tracking, OTP closeout, or smart dispatch is enabled yet.

## Backend contract
- `member-fulfillment` v1
- `partner-fulfillment` v1
- `admin-delivery-ops` v1
- DB migration: `delivery_fulfillment_foundation_v1`
- DB migration: `delivery_foundation_indexes_v1`

## Safety
- No old Store tables or columns were removed.
- Existing suborders are synchronized additively into `order_fulfillments`.
- Delivery jobs are created only for delivery fulfillments.
- New delivery tables have RLS enabled and are accessed through authenticated Edge Functions in this phase.

## Validation status
- Static source/import audit completed in the build workspace.
- Flutter SDK is not available in the current execution environment, so `flutter analyze` and device build are still required before promotion to Official.
