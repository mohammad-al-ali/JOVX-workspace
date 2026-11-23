# JOVX v0.16.69 — Release Hardening RC

This release keeps the approved production identity (`com.jovx.app`, JOVX icon/splash)
and hardens the Android production envelope.

## Applied
- Android 16 / API 36 compile + target are explicitly pinned.
- Release builds have no debug-signing fallback. A real upload keystore is mandatory.
- Production key material is excluded from source control; an example config is provided.
- Android backups and device-transfer extraction are disabled for app-private data.
- Cleartext HTTP traffic is disabled; JOVX runtime endpoints are HTTPS.
- `ACCESS_BACKGROUND_LOCATION` was removed. Courier trip tracking uses a location foreground
  service only while the courier is online with an active delivery.
- Build diagnostics and version metadata are unified at `0.16.69+1669`.

## External release prerequisites
- Replace `android/app/google-services.json` with the genuine Firebase Android app config
  registered for `com.jovx.app`; the current migrated file must not be treated as proof of
  Firebase registration.
- Create the production upload keystore on the trusted release machine and keep it backed up
  outside the source tree.
- Generate `pubspec.lock` with the actual pinned Flutter SDK via `flutter pub get`; it must not
  be fabricated manually.

## Additional backend hardening completed during release review
- `internal-member-reset-pin` is now live at v5. Recovery codes are consumed atomically, concurrent reuse is rejected, and IP/identifier rate limits are enforced. If recovery-code rotation fails after the PIN changes, the previous code is safely re-enabled so the member is never stranded without recovery.
- `family-member-activate` is live at v6 with a PostgreSQL-backed atomic claim/finalize/release lifecycle, rate limiting, and stale-claim recovery. The activation status constraint now explicitly permits the transient `processing` state used by that lifecycle.
- `member-family` is live at v4. Invite creation and family-member removal now run as atomic PostgreSQL transactions under a lock on the primary membership, preventing concurrent slot over-allocation and partial removal state.
- `internal-member-login` is live at v6. Member-role eligibility is checked before password verification, so Admin/Partner-only accounts cannot be password-probed or locked through the Member endpoint.
- A dedicated `internal-admin-login` v2 was added because the real Super Admin is not a Member and must never depend on Member authentication. Admin-role eligibility is checked before password verification. The Admin Flutter RC is hardened separately at v0.12.5.
- Retired Siwa image/migration endpoints were closed; public partner covers now resolve only active JOVX partner images from JOVX Storage.
- Public `store-events` writes are rate limited and bounded.

- `internal-partner-login` is live at v5. Partner-role assignment is checked before password verification and non-partner accounts receive a generic credential failure, preventing cross-role password probing and lockout abuse.
- `family-member-login` is live at v3 with the same role-before-password isolation, bounded payloads, per-IP/per-identifier rate limits, and primary-membership activity validation after successful Family authentication.
- Monthly reward eligibility is now enforced primary-only at every layer. `service_lock_reward_snapshot` filters `membership_kind='primary'`, database triggers reject Family rows in both reward snapshots and winners, and valid-winner accounting ignores voided draws so a void cannot consume a prize slot or distort fairness history.
- One pre-fix Family winner from an old test draw was preserved for audit but neutralized: its draw is `void`, the winner is `forfeited`, its claim secret was removed, and operational notification delivery was disabled where still pending. No historical financial ledger row was deleted or rewritten.
- A read-only integrity audit after remediation returned zero live issues across Family links/codes/cards, shared-wallet routing (excluding explicit `FAMILY_WALLET_MIGRATION%` records), Daily Rewards, monthly reward eligibility/claim secrets/snapshots, and active Admin/Partner auth assignments.

## Dependency note — Built-in Kotlin
`mobile_scanner 7.4.0` is intentionally retained. Its current Android build supports AGP 9 by conditionally avoiding KGP when Built-in Kotlin is enabled, but Flutter's migration flags are still kept conservative (`android.builtInKotlin=false`) until the trusted release machine is upgraded and the full plugin graph is verified under Flutter 3.47+. Do not flip this flag blindly merely to hide a warning.
