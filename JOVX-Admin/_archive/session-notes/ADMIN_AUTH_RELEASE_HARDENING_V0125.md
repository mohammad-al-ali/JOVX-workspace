# JOVX Admin v0.12.5 — Admin Auth + Release Hardening RC

## Why this release exists
The Admin app previously authenticated through `internal-member-login` and only then checked `jovx_staff` through `admin-console`. After Member role isolation was correctly hardened, the real Super Admin account (which intentionally has no Member membership) could no longer use that Member login path.

## Backend change — LIVE
- New Edge Function: `internal-admin-login` v2.
- `verify_jwt=false` is intentional because this endpoint is the credential exchange itself.
- Accepts Admin phone + 6-digit PIN.
- Looks up the shared internal Auth account, then confirms an active `jovx_staff` role **before** password verification. This prevents the Admin endpoint from acting as a password oracle or lockout path for Member/Partner-only accounts.
- Issues a session only for one of: `super_admin`, `admin`, `support`.
- Does not require a Member membership.
- Does not promote Partner/Courier/Member-only accounts to Admin.
- Atomic rate limits exist per IP and per Admin identifier.
- Wrong Admin PIN attempts do not mutate the shared Member/Partner account lock counters.
- Any failure while verifying the newly issued session against `admin-console` clears the local Admin session, including network/server failures; a partially verified login is never persisted.

## Flutter Admin change
- Admin login now calls `internal-admin-login` only.
- The login response must contain a valid Admin identity before the session is stored.
- `admin-console` overview is loaded immediately after login and must match the identity returned by the login endpoint. A mismatch clears the local session.
- Login UI is phone-only instead of the stale “phone or JVX” wording.

## Android release hardening
- Package remains `com.jovx.admin`.
- compileSdk/targetSdk pinned to API 36.
- Release builds cannot fall back to the debug signing key.
- Production signing is accepted only from `android/key.properties` or `JOVX_ADMIN_KEYSTORE_*` environment variables.
- Android backup/device-transfer extraction is disabled.
- Cleartext HTTP is disabled.
- Admin session remains in `FlutterSecureStorage`.
- Native image import now rejects unexpectedly large sources and downsamples before JPEG normalization to reduce OOM/image-bomb risk.

## Release gate
Run `RELEASE_GATE_WINDOWS.bat` on the trusted Windows release machine. The gate refuses to produce an AAB unless signing is configured, static security guards pass, `flutter analyze --fatal-infos --fatal-warnings` passes, all tests pass, and the release AAB builds successfully.

## Verification limitation in this workspace
This workspace has no Flutter/Dart SDK, so no claim is made that `flutter analyze`, `flutter test`, or `flutter build appbundle` passed here. The release gate is intentionally the final machine-verifiable step.

## Cross-role verification
The live Member, Admin, Partner, and Family credential endpoints now verify role assignment before password verification and return a generic credential failure for identities that do not belong to that mode. This prevents one login surface from being used as a password oracle or lockout path against another role.
