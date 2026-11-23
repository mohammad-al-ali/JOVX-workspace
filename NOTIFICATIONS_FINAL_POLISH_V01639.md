# JOVX v0.16.39 — Notifications Final Polish

Release-candidate visual and usability pass for Member > Notifications.

## What changed
- Rebuilt the notifications screen around the official JOVX ivory / deep-green / gold visual system.
- Added a compact unread summary hero with source counters for JOVX, rewards, store, and support.
- Moved **Read all** into the summary so the app bar stays clean.
- Added compact category filters with live result counts: all / offers / prizes / account.
- Reworked notification cards for clearer unread state, category identity, priority, timestamp, image/icon, and tap affordance.
- Added polished loading, empty, refresh-error, and stale-data states.
- Rebuilt notification preferences as grouped premium controls while preserving all existing preference fields.
- Kept push registration, read tracking, mark-all-read, destination routing, analytics tracking, and backend contracts unchanged.
- Corrected the app package version to `0.16.39+1639`.

## Safety / scope
Presentation-only refactor plus package-version correction. No Supabase schema, Edge Function, notification payload, routing contract, push registration protocol, or member data logic was modified.
