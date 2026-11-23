# JOVX v0.16.46 — Partner Store + Notification Reliability

Base: `JOVX-Flutter-v0.16.45-Family-Login-Activation-Final-Polish-Official`

## Partner details
- Partner details now loads the shared Store catalog once through `JovxController.loadStore()`.
- Products are linked strictly by `StoreProduct.partnerId == PartnerSummary.id`.
- A `متجر الشريك` section appears only when that partner has published products.
- Product cards show image, effective member price, original price when discounted, and open the real Store product details flow.
- Store catalog loading is de-duplicated in `JovxController` to prevent duplicate requests during rebuilds.

## Notifications — Android client
- Added `flutter_local_notifications` 22.3.0.
- Added Android channels matching the backend exactly:
  - `jovx_important` — max importance.
  - `jovx_general` — high importance.
- Added a dedicated status-bar notification icon.
- Foreground FCM messages now render as real Android notifications instead of only a SnackBar.
- Local notification taps preserve the existing deep-link routing and read/click tracking.
- FCM default channel/icon metadata added to AndroidManifest.
- Removed the hard-coded 1.8 second notification-bell delay.
- Bell and notification screen refresh immediately when a foreground push arrives.

## Notifications — backend reliability
Applied to Supabase project backend:
- Edge Function `notification-push-dispatcher` v5.
- Edge Function `notification-scheduler` v3.
- Migration `notification_outbox_reliable_dispatch_v1`.
- Migration `notification_device_wake_pending_push_v1`.
- Migration `notification_dispatch_timeout_hardening_v1`.

Reliability changes:
- Atomic `pending -> processing` claim with `FOR UPDATE SKIP LOCKED` prevents duplicate sends from concurrent dispatchers.
- New outbox rows kick the dispatcher immediately once per INSERT statement, not once per row.
- Scheduler still calls dispatcher every minute as a fallback.
- Re-registering an active device wakes `WAITING_FOR_DEVICE` pushes immediately.
- Rows tied to inactive device tokens are cancelled instead of waiting for 24 hours.
- Stale processing claims recover after 15 minutes.
- Push invocation timeout increased to 20 seconds.

## Verification performed
- Existing live pending push backlog was reprocessed: sent count increased from 29 to 39, while stale token rows were cancelled.
- Subsequent scheduler checks returned HTTP 200 repeatedly.
- Client channel IDs were checked against backend channel IDs.
- Partner store mapping is exact-ID based; no seller-name heuristics are used.

## Test focus on device
1. Fresh install/update, allow notification permission.
2. Send a normal admin notification with app in background: should appear in Android notification shade and as heads-up unless OS/user settings explicitly suppress pop-ups.
3. Send an important/order notification: should use the important channel and heads-up behavior.
4. Keep app open and send a push: should show a real local Android notification, not only an in-app SnackBar.
5. Tap notification from foreground/background/cold start and verify destination routing.
6. Open a partner with published products and verify `متجر الشريك` and product navigation.
