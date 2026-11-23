# JOVX v0.16.59 — Multilingual Entry & Onboarding RC

Base: `JOVX-Flutter-v0.16.58-Partner-Dynamic-Tint-Official.zip`

## Implemented
- Added a 3-page JOVX onboarding flow inspired by the clarity of Urban Point, while keeping the JOVX premium visual identity.
- Added persistent entry-language selection: Arabic, Kurdî (Kurmanji draft), English.
- Added automatic first-choice detection from the device language, with Arabic fallback.
- Added a compact language selector to onboarding and member login.
- Localized onboarding, member-login copy, and other-login option copy for all three entry languages.
- Added Arabic RTL and Kurdish/English LTR behavior for the entry experience.
- Switched entry typography between IBM Plex Sans Arabic and IBM Plex Sans for Latin-script languages.
- Reused existing local JOVX assets only; no new network dependency and no new image package.
- Persisted onboarding completion so it appears once for new/logged-out users.
- Existing signed-in members are explicitly marked as already onboarded so an app update cannot interrupt them.
- Preference-storage failures are isolated and cannot invalidate the secure member session.

## Deliberate safety boundary
This RC does **not** pretend that the full signed-in product is already translated.
The authenticated member experience remains Arabic/RTL until every production screen,
dynamic partner/offer content path, notification path, and Admin authoring flow has reviewed translations.
Arabic-only subroutes reachable from the localized login are also forced to RTL to prevent broken mixed-direction UI.

For Kurdish entry copy, the included Kurmanji wording is a working product draft and should receive a native Hasakah/Kurmanji review before a public multilingual release.

## Unchanged
- Supabase schema and production data.
- Authentication protocol and PIN behavior.
- Notification routing/deep-link logic.
- Partner dynamic tint logic.
- Store, points, savings, rewards, family and delivery business logic.

## Version
`0.16.59+1659`
