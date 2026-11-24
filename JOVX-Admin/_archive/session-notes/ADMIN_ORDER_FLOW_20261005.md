# Simplified order workflow — Admin 0.12.62+183

## Behavior

- One primary next-step action per order part: confirm and open archive draft → ready for pickup / departed for delivery → delivered. Cancellation is secondary and requires a reason. The old preparing step and Member OTP dialog are removed from the Admin path.
- Confirmation persists first and queues the Member notification «تم تأكيد طلبك». WhatsApp then opens a draft; sending remains a user action in WhatsApp. Reopening an archive draft never repeats confirmation or its notification.
- Grocery follows placed → confirmed → out_for_delivery → delivered (ready for existing pickup orders). The internal picking calculations run atomically at handoff, without an extra preparing notification. Actual weights are still required for weighted products; fixed quantities complete directly.
- Repeated state requests are idempotent. Buttons disable during an in-flight action. Failed archive launching offers the draft for copying and does not roll back a confirmed order.
- Archive numbers are server-owned nullable jovx_staff.archive_whatsapp_phone values; current fallback for all staff is the existing grocery number 963939709662. The existing grocery setting now says archive number.
- Admin handoff is recorded in a private, service-only table with the authenticated responsible staff identity. Existing partner/courier handoff mechanisms remain available; this release does not reactivate or rebuild the retired Delivery application. Delivery orders can be completed by Admin.
- Existing stock, points, savings and payment accounting remain authoritative. Fixed an existing points-refund ON CONFLICT target to match its partial unique index.

## Owner-requested cleanup

- Cleared 18 store orders and 7 grocery orders for the protected Member identity JVX-000001 from Admin and Member order lists and associated order notifications.
- This is logical removal with admin_archived_at: immutable order details and financial/inventory history remain retained. No database immutability trigger was disabled.
- Cancelled 10 unfinished store orders through the accounting path, releasing their stock and refunding 500 public points (5,000 internal units) for seven points orders. Completed grocery quantities were not returned to stock.
- Confirmed Member weekly/all-order RPCs return no old orders; the Admin API returns the other customer's one order. The protected card and membership stayed unchanged and active.
- A scoped audit event records the cleanup and refund. No public reset/purge endpoint was introduced.

## Verification

- 171 permanent Flutter tests passed; one temporary visual test rendered 12 Arabic screens at 390px and 320px with up to 1.6 text scaling. Analysis: no issues. Targeted UI tests were rerun after the accessible header adjustment.
- Seven existing backend loading/authorization tests passed.
- Database integration ran in a rolled-back transaction: pickup and delivery completion, staff authorization, rejected skipped steps, repeated confirmation/completion, exact-once points refunds, four Admin new-order notifications, three Grocery Member lifecycle notifications, and exact-once grocery stock consumption.
- Authenticated live Admin store/grocery endpoints verified after deployment. Member history checked under the protected Member claims. No test order or notification from the integration transaction was committed.
- Security advisors reviewed. The new private handoff table intentionally has no client policies; authenticated has neither INSERT permission nor EXECUTE on the new step RPC. Existing unrelated advisor findings remain outside this change. Reference: https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy
- Physical-device push delivery, WhatsApp sending and APK build must be checked on the user's device. Server enqueueing and draft preparation were verified; they do not prove device delivery or a WhatsApp send.

## Deployment

Applied three migrations in backend/order-flow/migrations. Current functions: admin-orders v10, admin-grocery-orders v17, admin-console v11, member-store v7, member-fulfillment v8. Member order RPCs filter archived orders. No manual SQL execution is needed by the package recipient.
