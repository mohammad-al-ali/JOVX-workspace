# JOVX Admin — Final External Release Gate

## Production signing
Configure a dedicated Admin keystore with either `android/key.properties` or:
`JOVX_ADMIN_KEYSTORE_PATH`, `JOVX_ADMIN_KEYSTORE_PASSWORD`, `JOVX_ADMIN_KEY_ALIAS`, `JOVX_ADMIN_KEY_PASSWORD`.

Release builds never use the Android debug key.

## Real build gate
Run `RELEASE_GATE_WINDOWS.bat` from the Admin project root on the release machine.
It requires Flutter >=3.47 stable, generates `pubspec.lock`, runs analyze/tests, builds and verifies the signed AAB, and records SHA-256/environment metadata.

Expected artifact:
`release-output/JOVX-Admin-v0.12.53+174-release.aab`

## Distribution recommendation
Keep JOVX Admin private/internal unless there is a specific business reason to publish it publicly. Admin credentials and Super Admin capabilities should never be supplied as public Play reviewer credentials unless a private/managed distribution workflow explicitly requires them.
