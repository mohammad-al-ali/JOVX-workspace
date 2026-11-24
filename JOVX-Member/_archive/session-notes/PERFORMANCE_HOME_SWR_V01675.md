# JOVX Member v0.16.75 — Home SWR RC

## Scope
Performance pass 4 only. This build keeps the previous startup, shared-network, and image-cache work intact and adds persistent stale-while-revalidate behavior to Home's live modules.

## Implemented
- Added `HomeSwrCache`, a small SharedPreferences envelope cache with retention and member isolation.
- Member-scoped cache keys use a stable fingerprint of the JWT `sub`; access tokens are never persisted in cache keys or values.
- Points Home cache persists only Home-facing aggregates (balance/value/status). Ledger rows, rewards, and member identity are not persisted in this cache.
- Points missions are restored from cache for immediate Home rendering, then refreshed in the background.
- Market Pulse is restored immediately for up to 6 hours and is explicitly marked stale until the live response replaces it.
- Notification unread count is restored immediately for up to 24 hours, while the existing delayed network refresh still runs.
- Fresh notification count is also cached after full notification loads, `mark_read`, and `mark_all_read`.
- Home hydrates market + points + missions concurrently instead of waiting for network-only modules.
- Points snapshot and missions refresh concurrently; a missions failure no longer clears a previously cached mission preview.
- Initial daily-points refresh does not emit a misleading delta snackbar from stale cache to fresh state.
- Live Market Pulse failure keeps the cached snapshot visible rather than blanking Home.

## Retention policy
- Market Pulse: 6 hours (rates should not look current when very old).
- Notification unread count: 24 hours.
- Points aggregates + missions: 48 hours.

## Expected behavior
On the second and later app launches, Home should paint the last known market/points/mission/unread state almost immediately from local storage. Network requests still run after the existing startup staggering and silently replace cached values when successful.

## Safety / compatibility
- No endpoint, auth, Supabase schema, or server contract changes.
- No change to the authoritative Points or Notifications screen behavior: their normal `load()` methods remain live-network reads.
- Cache is non-authoritative and all read/write failures are swallowed.
- Previous v0.16.74 Image Cache V2 behavior remains unchanged.

## Validation performed in this environment
- Version bumped to `0.16.75+1675`.
- Delimiter/static sanity check passed for all modified Dart files.
- Constructor compatibility checked for all repository call sites.
- Change-set reviewed against v0.16.74 to keep this pass scoped.
- Flutter SDK is not available in this environment, so `flutter analyze` / Android build must still be run on the normal build machine before promotion to Official.
