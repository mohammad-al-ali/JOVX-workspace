# JOVX Member Toolchain Lock

Release candidate: `0.17.34+1734`

- Flutter: stable, **>= 3.47.0** required by release gate.
- Dart: `>=3.12.0 <4.0.0`.
- Java/JVM target: 17.
- Android Gradle Plugin: 9.1.0.
- Kotlin plugin: 2.4.0.
- compileSdk: 36.
- targetSdk: 36.
- Google Services Gradle plugin: 4.4.4.
- `android.builtInKotlin=false` and `android.newDsl=false` remain intentionally pinned for the current plugin-compatibility path until a real clean Release build proves a migration can be made safely.

Do **not** upgrade Flutter, AGP, Kotlin, Firebase, mobile_scanner or other dependencies during release week without creating a new RC and re-running the complete gate.

`pubspec.lock` must be generated and committed/archived from the final release machine after `flutter pub get`; it is intentionally not fabricated by hand in this environment.
