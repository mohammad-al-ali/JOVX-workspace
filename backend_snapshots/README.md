# Backend snapshots

The old local v5/v3 authentication snapshots were removed from this final source package because the live Supabase backend has advanced beyond them during release hardening. Do not redeploy a historical snapshot from this package over production.

The compatible live backend state is documented in `FINAL_RELEASE_STATUS_V01670.md` and `RELEASE_HARDENING_V01669.md`.

## Current traceability snapshot (2026-08-28)
`current/member-savings-v6/index.ts` is the exact source family for the live v6 savings endpoint introduced by Final E2E ledger hardening. It adds delivered `grocery_orders` to the existing Store savings history without changing the client response contract.
