# Live Edge Functions — Payment / Financial Hardening

Verified live on 2026-08-28 against Supabase project `mxtyrcxofcswcrfcjvaf`.

- `admin-delivery-finance` — **v2**, verify_jwt=true, SHA256 `b3b3fa40e3891ef1a7be5264db322ad9def82fd1f3da401c1b86e2046f3d4358`
  - `create_settlement` calls `service_create_courier_settlement_v2`.
  - `settlement_status` calls `service_set_courier_settlement_status_v2`.
  - Existing `set_zone_earning` preserved.
- `admin-grocery-orders` — **v3**, verify_jwt=true, SHA256 `39d9214524ef3f72f832f1cd135ad9548d5fcf8a69757922bc0e141444ee3ccc`
  - Member order payload now includes `payment_status` and `paid_at`.
  - Grocery checkout is explicitly COD-only for the current release.
  - Client-supplied delivery fee is ignored; server-side zone pricing is authoritative.
- `courier-delivery` remains **v5**. Its job query already uses `select('*')`, so the new `delivery_jobs.settlement_id` is returned without an Edge deployment.

Database write protection intentionally makes the legacy settlement mutations in `admin-delivery-ops` fail if invoked directly; official Admin clients use `admin-delivery-finance` for settlement mutations from this release onward.
