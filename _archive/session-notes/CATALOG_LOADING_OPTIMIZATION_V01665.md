# JOVX Flutter v0.16.65 — Catalog Loading Optimization

Scope: performance-only catalog loading repair based on v0.16.64.

## Changes
- Removed HomeScreen's independent automatic catalog timer/forced refresh.
- JovxController is the single owner of automatic catalog freshness.
- Added a 10-minute in-memory/persisted freshness TTL using the existing cache timestamp.
- Preserved the existing in-flight request coalescing so concurrent callers share one network request.
- Boot now refreshes only when cached catalog data is missing/stale; fresh cached data is reused.
- Manual pull-to-refresh continues to use `force: true`.
- Existing stale cache remains visible if a refresh fails.

## Intentionally unchanged
- Supabase schema / Edge Functions
- member login/session behavior
- points, rewards, savings, notifications
- store catalog and orders
- partner/offer UI and navigation
- release signing
