# JOVX Member v0.17.5 — Error / Recovery Hardening

Base: v0.17.4 Payment / Financial Hardening.

## Member changes
- Grocery checkout keeps one fingerprint-scoped idempotency key across network retry and screen reopen.
- A timed-out checkout retries with the same key and never intentionally creates a second order.
- Member grocery orders refresh silently every 15 seconds while foreground and immediately after app resume, so Push is an accelerator rather than the only source of truth.
- Cancellation and substitution decisions reconcile the latest server state after uncertain network failures before encouraging another action.

## Shared backend recovery changes
- `20260828010258 delivery_otp_atomic_recovery_v1`: OTP delivery verification + finalization are one database transaction.
- `20260828010343 delivery_finalize_idempotent_atomic_guard_v1`: delivery finalization is idempotent and legacy proof updates atomically finalize the job.
- `20260828010800 delivery_recovery_trigger_acl_hardening_v1`: recovery functions are service-role only.
- `20260828011503 grocery_create_order_concurrent_idempotency_v1`: same-key concurrent checkout races return the existing order instead of a false failure.
- Live `courier-delivery` Edge Function v7 uses atomic OTP delivery and compare-and-set job transitions.

## Verification
- Static diff limited to grocery checkout/orders plus release snapshots.
- Dart delimiter/import/retry-path static QA passed.
- Supabase security/performance advisors showed no new recovery-specific blocker.
- `courier-delivery` v7 is ACTIVE with JWT verification enabled.

The new atomic OTP flow could not be exercised by a database DML rollback test in this environment because the attempted test query was blocked before execution. Flutter/Dart SDK and physical Android devices were not available, so no Flutter build/device E2E is claimed.
