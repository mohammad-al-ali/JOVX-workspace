# Grocery backend migrations

These migrations document the live **Dukan Al Hara** grocery foundation added on 2026-08-27.

- `20260827_grocery_foundation_inventory_v1.sql` — first-party grocery catalog, pricing, purchasing, inventory, lots, movement ledger, waste tracking, RLS and initial seed data.
- `20260827_grocery_foundation_hardening_v1.sql` — role/permission hardening, RPC authorization tightening, RLS cleanup and covering indexes.

## Important
Both migrations have already been applied to the live JOVX Supabase project. They are included here for source traceability and disaster recovery. Do **not** rerun them manually against production unless migration state has been checked first.

The seeded store `dukan_al_hara` is intentionally created with `active=false` and `accepts_orders=false`; the member app cannot start taking grocery orders until a later release explicitly opens it.

- `20260828_grocery_delivery_rewards_ledger_v1.sql` — Final E2E bug fix: realized Dukan Al Hara delivery savings and points are posted to the unified financial ledgers on successful OTP delivery. Applied live on 2026-08-28.

- 20260828_delivery_pre_pickup_requeue_v2.sql — courier pre-pickup failure requeues assignment without cancelling customer order.
- 20260828_grocery_empty_order_autocancel_v1.sql — auto-cancel grocery orders when no fulfillable items remain.
- `20260828_delivery_manual_requeue_attention_v1.sql` — manual courier requeues respect `max_reassignments`; exhausted jobs escalate to Admin attention. Applied live on 2026-08-28 (migration version 20260828002601).

## Error / Recovery hardening — 2026-08-28
- `20260828010258_delivery_otp_atomic_recovery_v1.sql`
- `20260828010343_delivery_finalize_idempotent_atomic_guard_v1.sql`
- `20260828010800_delivery_recovery_trigger_acl_hardening_v1.sql`
- `20260828011503_grocery_create_order_concurrent_idempotency_v1.sql`

## Rewarded-ad access hardening — 2026-09-09

- `20260909220000_secure_ad_rewarded_views_backend_only_rls.sql` — enables
  backend-only RLS on `public.ad_rewarded_views`, removes direct mobile-role
  privileges, and preserves service-role access. Applied live as
  `secure_ad_rewarded_views_backend_only_rls`.
- `../backend_tests/verify_secure_ad_rewarded_views_backend_only_rls.sql` —
  non-mutating permission regression check; executed successfully after the
  live migration.
