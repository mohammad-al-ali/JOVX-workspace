# JOVX v0.16.56 — IBM Plex Sans Arabic RC

Base: `JOVX-Flutter-v0.16.55-Notification-Navigation-First-Official.zip`

## Scope
- Replaced the global Cairo text theme with IBM Plex Sans Arabic.
- Propagated the IBM Plex Sans Arabic family through ThemeData and core component typography (AppBar, inputs, buttons, chips, navigation labels, snackbars).
- Replaced direct Cairo calls in the premium bottom navigation and premium Home widgets.
- Normalized unsupported heavy weights for IBM Plex Sans Arabic:
  - `w900` → `w700`
  - `w800` → `w600`
- Renamed the stale Home typography helper from `_tajawal` to `_plexArabic`.
- No routing, notification, Supabase, business logic, or navigation behavior changed.

## Status
Release Candidate for on-device visual validation before Official adoption.
