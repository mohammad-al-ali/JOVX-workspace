# JOVX Member v0.17.21+1721 — Dukan Launch Readiness

Focused polish for **دكان الحارة** without opening production orders or changing production inventory.

## Member changes
- Removed internal/test wording from Dukan customer UI.
- Product cards render `image_url` with a safe category-icon fallback.
- Checkout shows the server-owned delivery quote before confirmation:
  - delivery fee
  - expected total
  - delivery zone
  - ETA
  - minimum-order warning when applicable
- Delivery quote refreshes when city/area/cart quantities change.
- Checkout requires a complete phone/city/area/street address before submit.
- Final order creation remains server-authoritative for delivery price, stock reservation, weighted items, and idempotency.

## Safety
- Dukan production state is not opened by this release.
- No production products are activated/unarchived by this release.
