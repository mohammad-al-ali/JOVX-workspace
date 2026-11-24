# JOVX Delivery Stage 3 — Courier Mode v0.12.0 RC

Base: JOVX-Flutter-v0.11.0-Delivery-Stage2-RC

Implemented:
- Dedicated Courier login entry from JOVX login screen.
- Separate secure courier session storage and refresh path.
- Admin-created courier account with temporary PIN; first login forces permanent PIN.
- Courier dashboard with availability, assigned jobs, pickup/delivery state machine and OTP delivery confirmation.
- Foreground live location update during active jobs (15s best-effort while app is open).
- Member Orders show assigned courier, quoted ETA and courier last-location update time.
- Server login hardening: failed-attempt lock + IP rate limiting.

Intentional Stage 3 limits:
- No background GPS service yet.
- No route-based ETA/navigation provider yet; ETA remains zone quote, while member receives courier last known location metadata.
- No batching: one active JOVX job per courier.

Backend dependencies:
- admin-create-courier-with-pin v1
- internal-courier-login v2
- courier-first-login-pin v1
- courier-delivery v1
- admin-delivery-ops v4
- delivery_courier_auth_v1
- delivery_courier_auth_hardening_v1
