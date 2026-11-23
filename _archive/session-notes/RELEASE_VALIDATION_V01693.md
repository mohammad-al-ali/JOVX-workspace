# JOVX Member v0.16.93 — Home Responsive Balance RC

## Scope
Focused Home polish on top of v0.16.92 only.

## Implemented
- Rebalanced the minimal Home vertically so the assistant card sits near the bottom navigation instead of leaving a large dead area below it.
- Compact header and savings hero spacing without weakening the total-savings hierarchy.
- Reworked the two mini-stat pills to a two-line layout so long SYP values remain legible without crushing the entire label/value row.
- Reduced the Abu Watan assistant card height and portrait footprint.
- Assistant message is capped at 2 lines with a compact CTA.
- Local assistant recommendations now expose a real `شوف الفرصة` action that opens the referenced best partner.
- Added a Home-specific transparent Abu Watan cutout with the awkward lower medal removed and a soft alpha exit at the bottom edge.
- Kept savings/points calculations, API/Supabase behavior, navigation shell, and the removed Home cards untouched.

## Static validation
- `pubspec.yaml` version: `0.16.93+1693`.
- New asset exists under `assets/personal_assistant/` and is covered by the existing asset directory declaration.
- Home Dart files have balanced braces/parentheses/brackets.
- No calls were reintroduced for Savings Breakdown or Best Opportunity cards in the Home build.
- Archive integrity checked with `unzip -t` after packaging.

## Build status
Flutter/Dart SDK is not installed in this execution environment, so APK compilation is not claimed here. Treat this package as RC until device build/run passes.
