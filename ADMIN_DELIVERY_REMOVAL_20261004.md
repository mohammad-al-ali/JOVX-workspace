# Admin delivery removal — 2026-10-04

Base: `43e48194d558ce60563292f64b66b0f44157247e` on
`design/member-home-white-card-20260929`.

## Scope

- Removed the general delivery center, courier assignment, zones, dispatch,
  incidents, courier settlements, route IDs, capability grants, and repository
  methods used only by those screens.
- Removed trip work items, quick access, and active-trip metrics from Home and
  Operations. Server legacy delivery counters no longer influence their queues.
- Removed delivery controls from partner settings and product editing. New
  product edits support pickup or digital fulfillment. A legacy product requires
  an explicit supported choice before saving; opening it does not rewrite data.
- Historical store delivery orders remain visible and read-only. Pickup orders
  retain handoff-code completion. Audit history is retained under the remaining
  categories; its dedicated delivery filter is removed.
- Retired delivery navigation payloads fall back safely. Foreground delivery
  notifications and delivery notification taps are ignored by the client.

## Grocery exception and service boundaries

Grocery order intake, WhatsApp number/settings, start/reopen WhatsApp handoff,
completion, and Saturday–Friday reporting are preserved. The grocery order
screen and WhatsApp card are unchanged.

Read-only project verification confirmed the Admin config points to active
Supabase project `mxtyrcxofcswcrfcjvaf`, not Pilot Lab. No database, Edge Function,
server sender, account, or historical data changes were made. General Admin push
registration still uses the existing shared `admin-delivery-ops` endpoint.
Previously sent/server-generated FCM notifications may still be displayed by the
OS while the application is backgrounded; this change does not disable their
server sender.

## Validation

- Flutter 3.47.0 / Dart 3.13.0; dependencies resolved from the local cache.
  Repository dependency versions and lockfile are unchanged.
- `flutter analyze --no-pub --fatal-infos --fatal-warnings`: no issues.
- `flutter test --no-pub --concurrency=1 --reporter json`: **106 passed**, zero
  failures, final runner event `success: true`.
- Regression coverage includes retired links, preserved grocery/support links,
  legacy product save protection, historical delivery orders, pickup completion,
  home/operations priority, and existing grocery WhatsApp/inventory tests.
- Fixed pre-existing narrow-screen weekly navigation overflow, an ambiguous
  inventory test selector, four analyzer style issues, and stale color assertions
  to match the unchanged existing Admin palette.

Changes are confined to `apps/admin`. Member and Delivery apps, icons, versions,
and environment configuration are unchanged. No APK build, cloud workflow
dispatch, merge, or release was performed. Device verification remains with the
user's Android Studio build.
