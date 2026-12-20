# Known failing tests (baseline before any foundation work)

Measured on the original imported code (2026-11-24). Do not count these against a change; fix them in their own change.

**JOVX-Member** (2): `partner_portal_v1780_test` x2 ("wallet leads activity tab…", "pending sale remains blocked…": animation still
running after dispose; a test-harness fault from the font loader, not a screen bug).

**JOVX-Admin** (11): `admin_auth_release_hardening_v0126` (the manifest asks for `ACCESS_FINE_LOCATION`), `admin_commerce_phase3`,
`admin_navigation_contract_phase1` (the legacy operations route lands on `more`), `admin_records_phase5` x2, `admin_rewards_phase4`,
`grocery_inventory_navigation`, `release_quality` (greps a line `admin_api.dart` no longer has), `performance_v205`, `store_separation` x2.

Re-measured 2026-12-19 on `origin/main` 440cbf4 after the unnecessary tests were removed (source-text greps, dead code, duplicates,
constants). Removed with them: `qa_hardening_v01733_test` (stale version), the two `ads_repository_identity_regression_test` cases on the
unused `AdsRepository`, and the Admin `admin_async_lifecycle_v01253` and `admin_uat_polish_v01252` files.

**JOVX-backend**: no failures; 104 database-gated tests are skipped unless `JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE` is set.
