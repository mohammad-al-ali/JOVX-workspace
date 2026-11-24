# JOVX Member v0.16.64 — Card Activation Scan Only

- Removed manual card-code entry from the activation screen.
- Card activation now uses barcode scanning only.
- Expanded the camera to fill the activation body.
- Removed the redundant top scan label; kept flash and camera-switch controls.
- Moved verification guidance into a compact camera overlay.
- Updated camera failure guidance because there is no manual fallback.
- Added haptic feedback after a valid card scan is accepted by the backend.
- Kept invalid-scan/server errors visible as an in-camera overlay without reintroducing manual entry.
