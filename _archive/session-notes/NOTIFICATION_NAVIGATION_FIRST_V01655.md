# JOVX Member v0.16.55 — Notification Navigation First

- Keeps the v0.16.54 cold-start bootstrap and deterministic shell routing.
- Notification service is wired in parallel with local session restore.
- Initial notification routing is scheduled before token registration, permission checks, local notification channel setup, or analytics.
- markRead/opened/clicked/destination_opened are fire-and-forget after navigation.
- Product deep links push the product screen immediately; catalog initialization runs concurrently and the screen shows a compact loader.
- Orders deep links push immediately; StoreOrdersScreen loads orders itself while store initialization runs concurrently.
- Partner/offer deep links switch to Partners immediately and use cached catalog when available; cache misses resolve in the background.
- No Backend/Admin contract changes.
