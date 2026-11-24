# JOVX Member v0.16.70 — Final Pre-Release Status

Date: 2026-08-24

## Source status
- Full Flutter source reconstructed from the last complete Production Identity package and the approved hardening changes.
- Version: `0.16.70+1670`.
- Android application ID: `com.jovx.app`.
- compileSdk/targetSdk: 36.
- Static source audit: 31 Member checks PASS; no static FAIL.
- Test source suite present: 51 `*_test.dart` files.
- Android XML and JSON files parse successfully.
- Dart/Kotlin structural balance check passed.

## Live backend status
- Final production integrity audit: 26/26 invariants returned zero issues.
- Server Lab accounts/cards are quarantined from active production behavior.
- Pre-launch reward cycles/draws are archived/voided; no live claim secrets or claimable pre-launch winners remain.
- Role/family/card/reward/account-deletion invariants returned zero issues.
- Supabase project reports ACTIVE_HEALTHY.
- Duplicate account-deletion retention index warning was removed before the final advisor pass.

## Security Advisor interpretation
- Remaining `RLS enabled / no policy` findings are INFO for tables intentionally accessed through controlled service/RPC paths; RLS is enabled rather than open.
- Five authenticated `SECURITY DEFINER` Store RPC warnings remain intentional and were manually reviewed for `auth.uid()` / ownership or partner-staff authorization.
- Supabase leaked-password protection remains disabled intentionally because JOVX currently uses six-digit internal PIN credentials; enabling it globally without migration testing could break valid PIN flows.

## External final gate — intentionally not completed here
1. Firebase registration/config: COMPLETED for `com.jovx.app` with app ID `1:590190391452:android:a6edd2fc307d54944dbd59`. Runtime FCM validation remains part of the signed-build smoke test.
2. Configure the JOVX production upload keystore.
3. Run `RELEASE_GATE_WINDOWS.bat` on the trusted Flutter release machine. It generates `pubspec.lock`, runs analyze/tests, builds/signs/verifies the AAB and emits SHA-256.
4. Upload the resulting signed AAB to Google Play Internal Testing before Production.

No claim is made that Flutter analyze/test/AAB compilation ran in this workspace because Flutter/Dart is not installed here.
