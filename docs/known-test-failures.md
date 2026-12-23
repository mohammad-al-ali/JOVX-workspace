# Known failing tests (baseline before any foundation work)

Measured on the original imported code (2026-11-24). Do not count these against a change; fix them in their own change.

**JOVX-Member**: no failures (1772 pass, measured 2026-12-23). `qa_hardening_v01733_test` went with the unnecessary tests and
`partner_portal_v1780_test` x2 were deleted with the old partner dashboard (partner shell slice, 2026-12-20).

**JOVX-Admin** (7): `admin_auth_release_hardening_v0126` (the manifest asks for `ACCESS_FINE_LOCATION`), `admin_records_phase5` x2,
`grocery_inventory_navigation`, `release_quality` (greps a line `admin_api.dart` no longer has), `performance_v205`,
`store_separation` ("staff shortcut retains its store scope"). Four more went on 2026-12-23 with the Admin navigation cleanup
(phase 2): the `admin_commerce_phase3`, `admin_navigation_contract_phase1` and `admin_rewards_phase4` hub tests were rewritten for
the new tabs, and the `store_separation` 320px test passes again.

Re-measured 2026-12-23 on `origin/main` c5b35bb with the Admin dead-code removal (phase 1), and first on 2026-12-19 (440cbf4), after the unnecessary tests were removed (source-text greps, dead code, duplicates,
constants). Removed with them: `qa_hardening_v01733_test` (stale version), the two `ads_repository_identity_regression_test` cases on the
unused `AdsRepository`, and the Admin `admin_async_lifecycle_v01253` and `admin_uat_polish_v01252` files.

**JOVX-backend**: no failures; 104 database-gated tests are skipped unless `JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE` is set.
