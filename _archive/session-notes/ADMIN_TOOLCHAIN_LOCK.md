# JOVX Admin Toolchain Lock

- Version: `0.12.93+214`
- Application ID: `com.jovx.admin`
- Flutter stable >=3.47.0
- Dart >=3.12.0 <4.0.0
- Java/JVM 17
- Android Gradle Plugin 9.1.0
- Kotlin plugin 2.4.0 (applied to the Android app while built-in Kotlin is disabled)
- compileSdk/targetSdk 36
- `android.builtInKotlin=false`, `android.newDsl=false` intentionally pinned until a clean release-machine build validates a future migration.

Do not upgrade release-week dependencies without a new RC and full gate.
`pubspec.lock` must come from the final release machine; never fabricate it manually.
