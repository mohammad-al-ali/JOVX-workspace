# JOVX Admin Delivery Stage 3 — Courier Auth v0.8.0 RC

Base: JOVX-Admin-Flutter-v0.7.0-Delivery-Stage2-RC

Implemented:
- Secure JOVX courier account creation from Delivery Operations.
- Phone + temporary 6-digit PIN + vehicle setup.
- Temporary PIN is returned to admin for handoff; first courier login forces a permanent PIN.
- Only authenticated JOVX courier accounts are eligible for assignment.
- One active job per courier in Stage 3; reassignment releases the previous courier.
- Existing Delivery Zones and manual assignment workflow retained.

Backend dependencies:
- admin-create-courier-with-pin v1
- admin-delivery-ops v4
- delivery_courier_auth_v1
- delivery_courier_auth_hardening_v1
