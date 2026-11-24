# Partner Store Orders Hardening — v0.17.16+1716

Baseline: `0.17.15+1715`.

## Goal
Make the partner order screen rely on one authoritative server snapshot for the store suborder, fulfillment provider, and delivery job. Preserve the existing Store and JOVX Delivery state machines.

## Backend
- `partner_store_orders_v1()` now includes nested `fulfillment` and `delivery_job` data per suborder.
- No new endpoint was added.
- Existing authorization remains `auth.uid()` + active `partner_staff` assignment.
- Existing transition RPC remains `partner_store_set_status_v1()` → `service_set_store_suborder_status_v2()`.
- JOVX Delivery still blocks partner-side `out_for_delivery` / `completed`.

Migration:
- `backend_migrations/20260828_partner_store_orders_atomic_fulfillment_v1.sql`

## Flutter
- Partner Store Orders no longer performs a second `partner-fulfillment` network request.
- `PartnerStoreOrder` carries its authoritative fulfillment and delivery job from the same RPC response.
- Delivery actions are conservative when provider data is missing or inconsistent.
- JOVX Delivery and external-delivery orders are read-only for delivery progression from the partner screen.
- Partner-delivery orders retain the manual `خرج للتوصيل` → `تم التسليم` path.
- Ready labels are fulfillment-aware.
- Courier state labels include `pending_assignment`, `offered`, `waiting_pickup`, `otp_pending`, and failure states.
- Delivery jobs flagged `needs_attention` are visibly marked for admin follow-up.
- Added a cancelled-order filter.
- Added friendly handling for `JOVX_DELIVERY_MANAGED_BY_COURIER`.

## Backend validation performed
Production read audit before change:
- 26 partner suborders: 16 completed, 10 cancelled.
- Delivery suborders without fulfillment: 0.
- JOVX-ready without job: 0.
- JOVX completed while job not delivered: 0.

Atomic snapshot validation after migration:
- 26/26 rows returned.
- Latest order `JX-260827-001030`: `jovx_delivery` + `delivered` in the same RPC response.
- Delivery rows missing fulfillment: 0.

Rollback E2E:
- pending → accepted → preparing → ready: PASS.
- Ready JOVX order created/retained one pending-assignment delivery job: PASS.
- OTP proof rows after Ready: 1.
- Partner attempt to set `out_for_delivery`: blocked with `JOVX_DELIVERY_MANAGED_BY_COURIER`.
- Atomic snapshot returned provider `jovx_delivery` and job `pending_assignment`.
- Rollback cleanup: 0 test orders, 0 test suborders, 0 test jobs remain.

## Validation limitation
Flutter/Dart/ADB are not installed in the current container, so `flutter analyze`, `flutter test`, and device build/run are not claimed as executed.
