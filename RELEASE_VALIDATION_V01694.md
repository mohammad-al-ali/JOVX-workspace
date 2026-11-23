# JOVX Member v0.16.94 — Home Scratch + Arc Balance RC

## Scope
Focused Home composition pass on top of v0.16.93.

## Implemented
- Moved the household-savings hero slightly lower under the header for better breathing room.
- Restored a restrained decorative gold arc directly above the main savings amount; it is visual only and does not alter savings calculations.
- Added the existing Daily Rewards / Scratch flow back into Home as a compact card between savings and the personal assistant.
- Removed the large uncontrolled Spacer that previously pushed Abu Watan to the bottom of tall screens.
- Daily Scratch card now keeps a stable Home presence while the program is enabled: ready, continue, loading, and completed-for-today states are all represented.
- Completed state is non-interactive and reads `خلصت محاولتك لليوم` / `نلتقي بكرا بمحاولة جديدة`.
- Preserved Abu Watan card sizing, cutout, CTA behavior, savings/points logic, API/Supabase contracts, and bottom navigation.

## Layout target
Header → small breathing space → Savings Hero + decorative arc → Daily Scratch → Abu Watan → natural bottom breathing room.

## Static validation
- `pubspec.yaml` version: `0.16.94+1694`.
- No new dependencies or assets required.
- Daily Scratch continues to use the existing repository/reserve/reveal flow.
- Archive integrity is checked after packaging.

## Build status
Flutter/Dart SDK is not installed in this execution environment, so APK compilation is not claimed here. Treat this package as RC until device build/run passes.
