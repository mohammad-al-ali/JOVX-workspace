# JOVX Member v0.17.6 — Push Navigation & Observability

- Registers Member push tokens with app version `0.17.6` for device diagnostics.
- Keeps the existing Member deep-link handling for Store, Dukan Al Hara, support, rewards, savings, partners, products and orders.
- Shared backend snapshots add push delivery lifecycle observability and immediate wake-up of queued pushes when a matching device becomes active.
- Grocery/admin audience scoping and delivery-attention push coverage are recorded as shared backend changes.

Backend references:
- `notification-push-dispatcher` remains live at v8; no dispatcher redeploy in this release.
- Separate `admin-push-health` Edge Function was intentionally NOT deployed because the Supabase project is at its function-count limit. No plan upgrade or spend-cap change was made; the service-only database timeline is used instead.

Validation: static/source and backend checks only. No Flutter compile, physical-device FCM delivery or notification-tap device E2E was run in this environment.
