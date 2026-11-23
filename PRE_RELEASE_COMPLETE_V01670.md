# JOVX Member v0.16.70 — Pre-Release Complete RC

This RC is the consolidated production-hardening branch after v0.16.68 Official.

## Identity / Android
- Final application ID: `com.jovx.app`.
- App label: `JOVX`.
- Version: `0.16.70+1670` everywhere in source diagnostics/tests.
- Approved JOVX green/gold launcher/adaptive/round icon and splash.
- compileSdk/targetSdk pinned to 36.
- Release builds never fall back to debug signing.
- backups/data extraction disabled; cleartext traffic disabled.
- background-location permission removed.

## Local privacy
- Auth sessions use FlutterSecureStorage.
- Member PII cache migrated from SharedPreferences to FlutterSecureStorage with old-copy cleanup.
- Saved delivery address stored in secure storage.
- Notification lock-screen visibility is private.

## Role isolation
- Primary Member, Family, Partner, Courier and Admin login routes are server-isolated before password verification.
- Primary Member login is Primary-only.
- Family login is Family-only.
- Hero/card-scan Member authentication is Primary-only.
- Dedicated web account-deletion verification supports Primary and Family without weakening normal role isolation.

## Family / rewards / accounting
- Family activation, invite creation and removal use atomic PostgreSQL transactions.
- Activation codes use one-time atomic claims with stale-claim recovery.
- Primary owns monthly rewards and redemption authority.
- Family points/savings are attributed to the acting family membership but routed to the Primary wallet.
- Daily scratch and monthly giveaway eligibility are Primary-only at DB level.
- DB guards prevent Family snapshots/winners even if higher-level code regresses.
- Old ineligible test draw preserved as audit history but voided/forfeited and stripped of claim secret.

## Authentication hardening
- Member/Admin/Partner/Family/Courier login rate limiting.
- First-login setup tokens are one-time and rate limited.
- PIN recovery code consumption is atomic and one-time.
- Member/Partner activation codes are atomically claimed before account creation and finalized transactionally.
- Cross-role password probing / cross-role account locking is blocked.

## Account deletion
- In-app and external deletion request paths exist.
- External page supports Primary and Family.
- Completion is Super-Admin only.
- Concurrent execution is claimed atomically.
- Preparation correctly accepts the owned `processing` claim.
- Retained de-identified business records are idempotent by `(request_id, record_type, record_ref)`.
- Avatar/auth/personal-data cleanup path is implemented; financial/audit retention is de-identified where required.

## Courier location
- No `ACCESS_BACKGROUND_LOCATION`.
- Precise location disclosure appears before Android permission.
- Continuous location begins only for Online + active delivery job.
- Uses Android location foreground service with ongoing notification.
- Stops when the active trip ends or courier goes offline.

## Backend health
- Critical Edge Functions run with explicit role/rate-limit checks; internal service RPCs are service-role only.
- RLS remains enabled for internal tables.
- Scheduler/automation/delivery/order-expiry/rate-limit-cleanup Cron jobs are active.
- Recent sampled Edge/Auth/Postgres logs showed expected 200/successful jobs and no recent fatal operational errors.

## Final integrity audit
The live DB integrity suite returned zero live issues for role/card/family/reward/wallet invariants after hardening. Intentional immutable `FAMILY_WALLET_MIGRATION_OUT` ledger entries are excluded from anomaly checks.

## Not claimed
This environment does not have Flutter/Dart installed. No claim is made that `flutter analyze`, `flutter test`, or Release AAB compilation has executed here. `FINAL_EXTERNAL_BLOCKERS.md` defines the final release-machine gate.
