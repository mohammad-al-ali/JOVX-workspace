# JOVX Member — Store Header Balance v0.17.41

Base: `JOVX-Flutter-v0.17.40-Store-Search-Copy-RC.zip` (`0.17.40+1740`)
Successor: `0.17.41+1741`
Scope: Store header visual/layout only + required version metadata synchronization.

## Visual change
- Kept the JOVX wordmark in the true geometric center using a `Stack`.
- Moved store notifications and cart to the left side as a balanced two-action group.
- Moved orders/receipt action to the right side.
- Standardized action touch targets to 44x44 and icon size to 24.
- Preserved unread notification badge and cart-count badge behavior.
- Preserved all existing callbacks/navigation; no route or business-logic changes.

## Modified Dart files
- `lib/features/store/presentation/store_screen.dart`
- `lib/core/diagnostics/jovx_build_info.dart` (version only)
- `lib/core/config/jovx_config.dart` (version only)

## Version synchronization
- `pubspec.yaml`
- `PREINSTALL_GATE_WINDOWS.ps1`
- `RELEASE_GATE_WINDOWS.ps1`
- existing version assertion tests

## Static audit
- Source comparison against v0.17.40 shows only the Store screen plus version metadata Dart files changed.
- No `data`, `domain`, controller, network, backend, API, or routing implementation files changed.
- Store screen delimiter/nesting check passed.
- No stale `0.17.40+1740` references remain in executable/test metadata.

## Runtime note
Flutter SDK is not installed in this execution environment, so `flutter analyze` / device rendering were not run here. Device validation should confirm spacing on the actual target screen.
