# Member Pre-Install Hardening — 0.17.8+1708

This RC is prepared for the first real Android Profile/Release build and device validation.

## Changes

- Removed the courier-login entry point from the Member app and removed Member-only foreground-location-service permissions.
- Member keeps normal coarse/fine location for nearby/address use.
- Flutter/Dart constraints aligned to Flutter >=3.47.0 and Dart >=3.12.0.
- Runtime source contains no service-role/private key, localhost, emulator-only endpoint, cleartext HTTP endpoint, or known test courier PIN.
- Android cleartext traffic remains disabled.
- Release signing remains explicit and cannot silently use debug signing.
- `PREINSTALL_GATE_WINDOWS.ps1` was added for the trusted Windows build machine.
- `android/key.properties.example` contains placeholders only; no real signing secret is packaged.

## Static QA

- Dart delimiter/import/package dependency scan passed.
- Android XML parse passed.
- Firebase JSON parse and Android package match passed.
- Manifest hardening markers passed.

## Not claimed

Flutter/Dart are not installed in the preparation environment, and its Gradle wrapper cannot access the public distribution host. Therefore this document does not claim `flutter analyze`, `flutter test`, Profile APK, Release APK, physical-device performance, FCM delivery, or release-signing success. Run `PREINSTALL_GATE_WINDOWS.ps1` on the trusted Windows Flutter machine for those gates.
