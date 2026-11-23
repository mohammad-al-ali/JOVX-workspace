# JOVX Member 0.17.18+1718 — Partner Mode Final Hardening

Scope: close the remaining P1 Partner Mode gaps without changing member accounting, scanner transaction semantics, store-order state transitions, courier OTP, or Android/Firebase configuration.

## Partner push channel
- Added isolated `partner` app scope to the existing notification infrastructure.
- Partner device registration/unregistration uses authenticated RPCs and verifies active `partner_staff` ownership through `auth.uid()`.
- New partner store suborders queue one high-priority `partner_new_order` push for active staff of that partner.
- Existing `member`, `admin`, and `courier` scopes remain unchanged.
- Member and Partner use the same installation token sequentially; the UI does not run both roles concurrently.
- Partner token refresh is re-registered while a Partner session is present.
- Tapping a partner-order push opens Partner Store Orders when a Partner session exists, or Partner Login and resumes the orders destination after login.
- Foreground partner pushes refresh the visible Partner Store Orders screen immediately; 30-second polling remains as fallback.

## Manual product defaults
- New manually-created partner products now inherit seller fulfillment settings instead of being forced to pickup.
- `pickup + delivery` -> `both`; delivery-only -> `delivery`; otherwise -> `pickup`.
- Delivery fee and ETA default from the seller snapshot when applicable.
- Existing product edits preserve their current fulfillment settings.

## Backend contract
Migration: `partner_push_scope_and_order_queue_v1`
- `notification_device_tokens.app_scope`: member/courier/admin/partner
- `app_push_outbox.app_scope`: member/courier/admin/partner
- `partner_register_push_device_v1`
- `partner_unregister_push_device_v1`
- `queue_partner_store_order_push_v1` trigger on `store_suborders`

Edge Function:
- `notification-push-dispatcher` v9 adds partner scope and treats `partner_new_order` as high priority.

## Protected contracts unchanged
- 100 stored legacy currency units = 1.00 current SYP.
- Scanner Verify/Quote/Confirm/Reversal and idempotency unchanged.
- Partner order transitions remain pending -> accepted -> preparing -> ready.
- JOVX Delivery owns out_for_delivery/completed for JOVX-delivery orders.
- OTP and courier finalization unchanged.
