# JOVX Admin v0.12.6 — Pre-Release Complete RC

- Dedicated Admin authentication endpoint; no dependency on Member login.
- Active Admin role checked server-side.
- Android identity: `com.jovx.admin`, JOVX Admin label, approved JOVX icon/splash family.
- compileSdk/targetSdk 36.
- Mandatory non-debug Release signing.
- Backup/data extraction and cleartext transport disabled.
- Secrets/sessions stored through secure storage.
- Release gate validates toolchain, static security, tests, AAB build/signature and SHA-256.
- Account deletion operations list is available to authorized admin/support roles; actual completion is Super Admin only.

This environment has no Flutter/Dart SDK, so final analyze/test/AAB execution remains a release-machine gate rather than a claimed local pass.
