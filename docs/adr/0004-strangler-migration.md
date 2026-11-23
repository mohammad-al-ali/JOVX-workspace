# ADR 0004 — Migrate by strangler pattern, one feature at a time

Status: accepted

**Decision.** No big-bang rewrite. For each feature: (1) read the legacy Supabase function/RPC/SQL and the Flutter feature,
(2) implement the Spring endpoint with tests, (3) point the Flutter repository at the API client, (4) delete the legacy call and dead code,
(5) update `docs/migration-map.md`. Each step lands as its own small branch/PR.

**Order.** Foundations first (auth/session, API client, error model, Riverpod root), then read-only features, then write features,
then money/points/stock features last (highest risk, need idempotency and strong tests).
