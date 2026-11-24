# JOVX Member v0.16.72 — Startup Fast/Parallel RC

## Scope
This pass changes startup scheduling only. It deliberately does not introduce the shared HTTP client, image-cache V2, persistent Market/Points cache, local font bundle, or rebuild audit planned for later passes.

## Changes
- `runApp()` now executes before Firebase initialization and before the async system-UI mode call.
- `controller.boot()` and notification/Firebase initialization run in parallel after Flutter is mounted.
- Cold-start notification payloads seed the shell tab as soon as FCM/local notification launch data becomes available; mounted shells still use the normal router fallback.
- SharedPreferences, secure member session, member cache, catalog cache, and catalog timestamp reads start concurrently.
- Existing cached member/catalog data gets a progressive SWR refresh delay; missing data is still fetched early.
- Home live-only requests are staggered: Market Pulse, points/daily claim, unread notification count, and ad decision no longer all launch on the first frame.

## Expected behavior
- Flutter first frame should appear sooner on a cold process start.
- Cached Home should become interactive before background refresh traffic ramps up.
- A fresh install / empty cache can still fetch critical member/catalog data early.
- Notification deep links remain supported; in the rare race where AppShell mounts before FCM returns the initial message, the normal notification router switches tabs after mount instead of blocking first paint.

## Validation gates
1. Normal icon cold start to Home.
2. Warm resume.
3. Cold start by tapping a push notification to partners/store/profile.
4. Home pull-to-refresh still forces all expected refreshes.
5. Login/logout and guest flows remain unchanged.
