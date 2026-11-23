# Static Release Audit — PASS_WITH_DEFERRED_EXTERNAL_GATES

- Checks executed: 28
- Member test files present: 51

- PASS — all XML parses
- PASS — all JSON parses
- PASS — Dart/Kotlin structural balance
- PASS — version 0.16.70+1670
- PASS — applicationId com.jovx.app
- PASS — namespace com.jovx.app
- PASS — API 36 pinned
- PASS — no debug signing fallback
- PASS — release non-debuggable
- PASS — backup disabled
- PASS — cleartext disabled
- PASS — background location absent
- PASS — foreground location declared
- PASS — publishable Supabase key only
- PASS — no JWT-looking literals in lib
- PASS — no PEM private key
- PASS — no cleartext HTTP in Dart
- PASS — no TODO/FIXME/HACK in Dart
- PASS — no print() in production Dart
- PASS — PII cache secure
- PASS — address secure
- PASS — notification visibility private
- PASS — continuous location active-trip only
- PASS — prominent courier disclosure
- PASS — release gate exists
- PASS — 51 tests present — 51
- PASS — icon/splash assets exist
- PASS — Firebase package maps to com.jovx.app — com.jovx.app

- PASS — Firebase production registration: `com.jovx.app` maps to genuine Firebase app ID `1:590190391452:android:a6edd2fc307d54944dbd59`.
- DEFERRED — pubspec.lock: generate only with `flutter pub get` on the trusted release machine.
- DEFERRED — Flutter analyze/test/AAB: Flutter SDK is not installed in this workspace; run `RELEASE_GATE_WINDOWS.bat`.
