# JOVX Member v0.17.10 — Release Gate Fix RC

Baseline: `JOVX-Flutter-v0.17.9-Member-Experience-Polish-RC.zip` (`0.17.9+1709`)

Target: `0.17.10+1710`

## Why this RC exists

The Member Experience Polish runtime changes from v0.17.9 are preserved. This RC fixes release-validation metadata and gate logic discovered during the final release audit.

## Fixes

- Updated `TOOLCHAIN_LOCK.md` from the stale `0.16.70+1670` release-candidate label to `0.17.10+1710`.
- Updated `RELEASE_GATE_WINDOWS.ps1` to validate the current app version instead of the obsolete `0.16.70+1670` value.
- Removed the false Firebase gate failure caused by rejecting a legacy Firebase client that may coexist in `google-services.json`.
- The release gate now parses `google-services.json` and validates the Firebase client whose Android package is exactly `com.jovx.app`.
- The current `com.jovx.app` Firebase client must exist, have a non-empty `mobilesdk_app_id`, and must not use the known legacy app id.
- Release artifact naming now derives from the current expected version so it cannot silently keep an obsolete version string.
- Added explicit exit-code checks after Flutter commands in the release gate.
- Release environment output now records Firebase package/app-id alongside the artifact hash and Flutter version.

## Compatibility

No business logic, Firebase configuration file, package ID, authentication flow, backend contract, Admin/Delivery integration, notification architecture, QR flow, Production Hold, or backend migration/snapshot is changed in this RC.

## Validation status

The current execution environment does not contain Flutter/Dart/ADB, so the real Flutter release gate and device regression are still pending. Static audit is performed before packaging, and this RC is a validation candidate until `PREINSTALL_GATE_WINDOWS.ps1` / `RELEASE_GATE_WINDOWS.ps1` pass on the trusted Windows release machine and device testing is completed.
