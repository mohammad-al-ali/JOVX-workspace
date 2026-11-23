# JOVX Member 0.17.19+1719 — Ads Controlled Launch

- Adds `home_spotlight` to Home using the existing JOVX Ads decision engine.
- Ads stay invisible while backend `jovx_ads_runtime.enabled` is false.
- Home ad carousel loads after core Home content to protect first-frame performance.
- Pull-to-refresh invalidates the Home ad decision and rebuilds the slot.
- Empty ad decisions are no longer cached for 10 minutes, so controlled enablement is visible after refresh.
- Existing Offers and Partners sponsored slots remain unchanged.
- No Core, Partner, Delivery, OTP, finance, membership, or currency contract changes.
