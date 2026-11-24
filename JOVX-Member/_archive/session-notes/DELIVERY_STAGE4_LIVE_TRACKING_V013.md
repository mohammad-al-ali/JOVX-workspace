# JOVX Delivery Stage 4 — Live Tracking v0.13.0 RC

- Android background-capable courier location stream using Geolocator foreground service.
- Tracking runs only while a delivery job is active; persistent notification is shown.
- Checkout can pin the drop-off GPS point; editing the textual address clears stale coordinates.
- Member order tracking map with OpenStreetMap tiles and 12s refresh while the sheet is open.
- Server-side live distance + ETA fields on delivery_jobs.
- Courier screen shows live ETA and opens the drop-off point in external maps.
- Delivery status events create in-app store notifications and a push outbox entry.
- Push provider delivery is NOT active yet: Firebase/APNs credentials are not present in this project.
- Map tiles use the public OpenStreetMap endpoint for RC/pilot only; production should move to a dedicated tile provider/cache plan.
