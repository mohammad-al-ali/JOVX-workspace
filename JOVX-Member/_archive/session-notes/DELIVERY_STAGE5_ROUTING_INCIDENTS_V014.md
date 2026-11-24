# JOVX Delivery Stage 5 — Member/Courier v0.14.0 RC
- Road routing via server-side delivery-route adapter (OSRM-compatible) with fallback geometry/ETA.
- Member live tracking map renders road geometry, route distance and route ETA.
- Courier refreshes route during active tracking and reports incidents by category/severity.
- Courier may cancel only before pickup; post-pickup cancellation requires admin handling.
- Delivery fees and courier earnings are separated at zone/order level.
- No FCM/APNs credentials are bundled; external push remains push-ready, not activated.
