# JOVX Member v0.16.51 — External Push Tap Android Fix

- Keeps the v0.16.50 centralized notification deep-link router unchanged.
- Adds an Android intent-filter for legacy `FLUTTER_NOTIFICATION_CLICK` pushes.
- Live `notification-push-dispatcher` was upgraded to v7 and no longer sends the legacy `click_action`.
- This combination makes system-tray taps and in-app notification taps converge on the same payload router.
- No notification channel, family-prize policy, currency, store, or membership logic was changed.
