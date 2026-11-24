# JOVX Member — Visual Identity V3 + Home V3 — v0.17.26

Base: `JOVX-Flutter-v0.17.25-Rewarded-Ads-RC.zip`.

## Scope
Visual identity and Home composition only. No backend contract, repository endpoint,
points rule, savings rule, membership rule, ads decision logic, or reward eligibility
logic was changed.

## Foundation
- Production V3 color roles: Evergreen / Emerald / Mint / Warm Accent.
- Reduced global corner radii and shadows.
- Unified `core/design` -> `core/theme` compatibility aliases.
- IBM Plex Sans Arabic product type scale declared centrally with safe fallbacks.
- Light theme rebuilt and full dark theme foundation added.
- Vector-free in-code JOVX symbol painter added for reliable brand rendering.

## Home V3
- Light-first canvas.
- Compact brand header with profile + notifications.
- One Personal Value Hero answering: total savings, points, membership days.
- Savings details is the single primary CTA.
- Daily reward remains intact but visually aligned to V3.
- Ads remain below personal value and daily reward, with a clear discovery heading.
- No personal-assistant characters or legacy Home V2 identity elements are used.

## Safety
- Existing refresh/SWR/savings/points/ad destination logic is retained.
- Old Home V2 widgets remain in source temporarily for regression references/tests,
  but the active Home screen no longer imports or renders them.
