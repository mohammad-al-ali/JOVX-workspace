# JOVX Member Visual Identity V3 — Complete Pass — v0.17.32

## Scope
A complete member-facing visual identity pass was applied on top of v0.17.31 without intentionally changing business logic or API contracts.

### Unified globally
- Evergreen / Emerald / Mint / Warm Accent roles
- IBM Plex Sans Arabic typography scale
- card, input, button, chip, segmented control, tabs, list tile, dialog and bottom-sheet styling
- bottom navigation and semantic selected states
- member-facing surface colors migrated away from legacy beige/gold-heavy palette
- shared V3 chrome components added for brand rows, page intros, surfaces, icons, sections, empty/error states, pills and hero panels

### Member flows covered
- Home V3
- Card V3
- Partners discovery
- Partner details via shared palette/theme
- Store discovery
- Product details
- Cart
- Checkout
- Orders and store notifications
- Points / rewarded ads / rewards
- Savings
- Profile / family
- Notifications
- Login / onboarding / card activation
- Account/privacy/support surfaces through global theme
- Loading / empty / error / dialogs / sheets through shared theme and semantic components

## Safety
- Existing repositories, endpoints, routing contracts, IDs, card QR security flow and business calculations were not intentionally changed.
- Warm Accent remains a reward/value cue rather than a general navigation color.
- Static checks were run in the build environment. Flutter/Dart SDK is not installed here, so device build/analyze remains an external release gate.
