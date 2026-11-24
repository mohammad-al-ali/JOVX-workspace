# JOVX Pre-Install Readiness — JOVX 0.17.19+1719

## Static audit status

- Android application id: `com.jovx.app`.
- `google-services.json` contains the matching Android package.
- compileSdk/targetSdk: 36.
- Android Gradle Plugin: 9.1.0.
- Gradle wrapper: 9.3.1.
- Java/JVM target: 17.
- Flutter constraint: >=3.47.0.
- Dart constraint: >=3.12.0 <4.0.0.
- cleartext traffic disabled.
- no localhost / 10.0.2.2 / cleartext HTTP endpoint in runtime source.
- no Supabase service-role/private key in runtime source.
- release build is never allowed to fall back to debug signing.
- Firebase push default icon/channel are configured in the Android manifest.
- Member no longer exposes the courier login route; courier access is isolated to the Delivery app.

## Performance measurement

Profile/debug builds emit only safe timing names/status/durations. No token, PIN, request body, address, or member data is included. Filter console/logcat for: `[JOVX PERF]|[JOVX NET]`.

## External release blocker

The source archive intentionally does **not** include a real keystore or `android/key.properties`. A trusted release machine must provide signing credentials. `android/key.properties.example` is only a template.

## Windows gate

From this project directory in PowerShell:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\PREINSTALL_GATE_WINDOWS.ps1
```

This creates a Profile APK after `pub get`, analysis, and tests. To also attempt the signed Release APK after signing has been configured:

```powershell
.\PREINSTALL_GATE_WINDOWS.ps1 -Release
```

The audit environment that prepared this RC did not have Flutter/Dart installed, so an actual Flutter compile is intentionally **not** claimed here.
