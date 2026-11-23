# JOVX Member Rewards Simple v0.17.24

Static validation completed in the packaging environment:
- pubspec version: 0.17.24+1724
- reward-only products excluded from the normal cash store catalog in the client
- Rewards section labelled "مكافآت JOVX"
- Dart delimiter scan passed
- package ZIP integrity must pass before release

Required on the real Flutter release machine before baseline adoption:
1. `flutter pub get`
2. `flutter analyze`
3. `flutter test`
4. device smoke test / `flutter run`
5. signed release build gate
