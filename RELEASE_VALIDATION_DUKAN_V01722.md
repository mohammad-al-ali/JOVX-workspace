# Release validation — Member 0.17.22+1722

Completed in this audit environment:
- Dart/Kotlin modified-file delimiter/static structure checks passed.
- `pubspec.yaml` YAML parse passed.
- Backend SQL hardening tests passed against Production without persisting test data.
- Backend Edge Functions used by this client are deployed and ACTIVE.

External release-machine gate still required:
1. Install Flutter stable >= 3.47.0.
2. Run `flutter pub get` to generate the real `pubspec.lock`.
3. Archive/commit that lockfile.
4. Run `flutter analyze`.
5. Run `flutter test`.
6. Run `RELEASE_GATE_WINDOWS.ps1` / build the signed release AAB.

The lockfile is intentionally not fabricated by hand.
