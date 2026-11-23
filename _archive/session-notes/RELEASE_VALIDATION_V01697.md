# JOVX Member v0.16.97 Grocery Order Engine RC

- Adds GroceryRepository + grocery domain models for the member-side order engine.
- Live backend: transactional FEFO reservations, actual-weight fulfillment, substitutions, packing, ready state, cancellation and audit events.
- The Dukkan Al Hara storefront remains fail-closed (`active=false`, `accepts_orders=false`) until member UI integration is finished.
- Backend smoke tests passed for weighted picking, reservation release, no-substitution removal, packing/ready, and best-match substitution.
- Flutter/Dart SDK was not available in the execution container, so no APK/device build was performed here.
