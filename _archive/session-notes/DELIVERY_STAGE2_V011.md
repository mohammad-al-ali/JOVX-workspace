# JOVX Member v0.11.0 — Delivery Stage 2 RC

Base: JOVX-Flutter-v0.10.1-Delivery-UX-Fix-RC

Implemented:
- Saved member delivery addresses via member-checkout.
- Server-authoritative delivery quote by city/area/provider.
- Provider selection per seller: Partner Delivery or JOVX Delivery.
- Checkout uses create_order_v3 with provider and quoted fee persisted to fulfillment/job.
- Orders show courier summary when assigned.
- Member can generate a 6-digit delivery OTP; only SHA-256 hash is stored server-side.
- Existing pickup and partner delivery flows remain backward-compatible.

Backend dependencies:
- delivery_addresses_zones_pricing_v2
- delivery_courier_proof_workflow_v1
- delivery_finalize_order_v1
- member-checkout v1
- member-fulfillment v2
- courier-delivery v1

Validation:
- Relative import audit passed.
- Delimiter/static structural audit passed.
- Flutter SDK unavailable in execution environment, so flutter analyze/build still required before Official promotion.
