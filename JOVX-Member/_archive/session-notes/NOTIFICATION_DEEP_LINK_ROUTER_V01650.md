# JOVX Member v0.16.50 — Notification Deep-Link Router

- Added a deterministic notification navigation router for every destination offered by Admin.
- `home` now selects the actual Home tab in AppShell instead of doing nothing.
- Added top-level tab routing for partners, store, membership/card and profile/account aliases.
- Added fallback behavior for missing partner/product/support targets.
- Added Cold Start pending-tap retry until Navigator is ready.
- `destination_opened` analytics are emitted only after successful navigation.
- Existing notification delivery reliability, channels and family-prize protections are preserved.
