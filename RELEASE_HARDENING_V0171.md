# JOVX Member v0.17.1+1701 — Release Hardening RC

## Included
- Member push routing from v0.17.0 retained.
- Store Orders polling now pauses while the app is backgrounded and refreshes on resume.
- Delivery tracking polling now pauses while backgrounded and prevents overlapping snapshot requests.
- Release security posture retained: `allowBackup=false`, cleartext disabled, release build not debuggable, release signing required.
- No runtime service-role/private credentials are bundled in active app source.

## Backend hardening validated with this RC
- Direct authenticated access to service-only tables is revoked; authorized member RPCs continue to work.
- Store/grocery idempotency, stock exhaustion, out-of-coverage and cancellation protections passed rollback tests.
- Test/demo catalog rows were archived server-side for production safety.

## External release gates
- Flutter/Gradle compile + physical Android smoke test must be run on a machine with Flutter SDK.
- Supabase leaked-password protection should be enabled from Auth settings before public launch.
- Real catalog/inventory must be loaded before storefront launch because demo products are archived.
