# JOVX Home V2 Runtime Fix — v0.16.81 RC

## Symptom
On the physical Android device, Home V2 rendered as a blank/off-white body while the bottom navigation continued to work. The older Home rendered normally.

## Root cause fixed
`HomeV2AbuWatanCard` was placed inside a vertical sliver with unbounded height and used a `Row` with `CrossAxisAlignment.stretch`. That combination can push an infinite height constraint into the row children during layout. In a release build this can abort layout for the Home sliver and leave the body blank.

## Changes
- Bound Abu Watan card to a finite 164px height.
- Removed vertical `stretch` from the unbounded row.
- Bound the Abu Watan artwork itself to the card height.
- Added an asset `errorBuilder` so a missing/corrupt mascot asset cannot blank Home.
- Added a local JOVX text fallback for the header logo asset.
- No backend, database, navigation, savings logic, or catalog logic changed.

## Version
`0.16.81+1681`

## Test
1. Cold launch the app.
2. Confirm Home header, savings hero, Abu Watan card, savings breakdown, best opportunity, and quick actions all paint.
3. Switch tabs and return to Home.
4. Pull to refresh.
