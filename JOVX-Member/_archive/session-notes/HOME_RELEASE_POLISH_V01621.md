# JOVX Member v0.16.21 — Home Release Polish RC

Base: `JOVX-Flutter-v0.16.20-Partner-Details-Final-Architecture-Official.zip`.

## Scope
Home release-polish only. No Backend, Supabase schema, authentication, membership calculation, points economy, partner transaction logic, or checkout contracts were changed.

## Changes
- Rebuilt the Home quick-action dock as three explicit destinations: `وفّر` → Partners, `تسوّق` → Store, `الجوائز` → My Rewards.
- Removed the incorrect coupling between the rewards shortcut and the daily-login-points toggle.
- Tightened the market pulse visual hierarchy so each metric uses a short label plus a separate trend value instead of long captions that truncate.
- Reduced Savings Hero height from 260 to 244 logical px while preserving the savings gauge and member value hierarchy.
- Improved Spotlight ad responsiveness: wider text region, two-line title support, stronger readability gradient, focused card copy, slightly safer minimum height.
- Reduced Smart Deal hero height and added category-aware fallback artwork so missing partner images no longer create a large flat green void.
- Location activation is no longer styled as if it were a deal; it is now a separate light utility prompt.
- When location is unavailable, the real highest-discount deal remains visible independently.
- Removed the misleading Home membership progress calculation that assumed a fixed 365-day membership term. The card now displays the server-provided remaining days without inventing a denominator.

## Release blocker discovered
`PremiumMarketPulse` is still fed hard-coded placeholder values from `home_screen.dart` (`temperatureC`, USD, gold). This is not acceptable for a production release. The visual component is polished here, but live local data must be connected to a trusted source/backend before launch.

## Validation in this environment
- Structural delimiter scan performed after editing.
- Added source-level regression test `home_release_polish_v01621_test.dart`.
- Updated the stale Home composition ad-height assertion.
- Flutter/Dart SDK is unavailable in this environment, so `flutter analyze`, `flutter test`, APK build, and device screenshot verification are not claimed.
