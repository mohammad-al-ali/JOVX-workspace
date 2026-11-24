# Known failing tests (baseline before any foundation work)

Measured on the original imported code (2026-11-24). Do not count these against a change; fix them in their own change.

**JOVX-Member** (3): `qa_hardening_v01733_test` (expects version 0.17.67, project is 0.17.88);
`partner_portal_v1780_test` x2 ("wallet leads activity tab…", "pending sale remains blocked…": animation still running after dispose).

**JOVX-Member, since the member auth switch** (11, left failing on purpose): `ads_repository_identity_regression_test` x10 and
`daily_delivery_v1782_test` ("delivery uses existing endpoint and customer session"). They exercise features that still call Supabase with
the member session, which the legacy client now refuses (`FEATURE_NOT_MIGRATED`). They turn green when ads and daily delivery migrate
(`migration-map.md` sections 5 and 6); do not skip or delete them.

**JOVX-Admin** (16): `admin_auth_release_hardening_v0126`, `admin_async_lifecycle_v01253` x2, `admin_commerce_phase3`,
`admin_navigation_contract_phase1`, `admin_uat_polish_v01252`, `admin_records_phase5` x2, `admin_rewards_phase4`,
`grocery_inventory_navigation`, `membership_renewal`, `release_quality` x2, `performance_v205`, `store_separation` x2.

**JOVX-backend**: no failures; 104 database-gated tests are skipped unless `JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE` is set.
