# JOVX Member v0.17.22+1722 — Dukan Hardening RC

Successor to `0.17.21+1721`.

Implemented:
- Server-provided canonical delivery cities/areas via `admin-grocery-orders?section=delivery_options`.
- Stale delivery-quote response protection using request fingerprinting.
- Full address and phone validation before checkout.
- Client defense against catalog rows with missing/zero list price.
- Grocery product images use `JovxCachedNetworkImage` instead of raw `Image.network`.
- Automated grocery checkout-rule tests added.
- Version metadata and Windows release/preinstall gates synced to `0.17.22+1722`.

Production orders are intentionally still controlled by the backend `accepts_orders` flag.
