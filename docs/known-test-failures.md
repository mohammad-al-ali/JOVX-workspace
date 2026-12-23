# Known failing tests (baseline before any foundation work)

Measured on the original imported code (2026-11-24). Do not count these against a change; fix them in their own change.

**JOVX-Member** (0): no known failing test. `partner_portal_v1780_test` was deleted with the old partner dashboard (2026-12-20) and
`qa_hardening_v01733_test` with the test cleanup.

**JOVX-Admin** (6): `admin_auth_release_hardening_v0126` (the manifest asks for `ACCESS_FINE_LOCATION`), `admin_records_phase5` x2,
`grocery_inventory_navigation`, `release_quality` (greps a line `admin_api.dart` no longer has), `performance_v205`.
Measured 2026-12-24 on the merge of the Admin cleanup (phases 1 and 2, in-app update parity) with `origin/main` d7416fb5: 728 pass.

Re-measured 2026-12-23 on `origin/main` c5b35bb with the Admin dead-code removal (phase 1), and first on 2026-12-19 (440cbf4), after the unnecessary tests were removed (source-text greps, dead code, duplicates,
constants). Removed with them: `qa_hardening_v01733_test` (stale version), the two `ads_repository_identity_regression_test` cases on the
unused `AdsRepository`, and the Admin `admin_async_lifecycle_v01253` and `admin_uat_polish_v01252` files.

**JOVX-backend**: no failures; 104 database-gated tests are skipped unless `JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE` is set.
