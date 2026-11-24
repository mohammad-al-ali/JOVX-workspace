# JOVX Rewarded Ads — v0.17.25

- Adds a dedicated **شاهد واربح** entry from Points.
- Local rewarded videos come from the existing JOVX Ads engine (`rewarded_watch`).
- Video must finish before the server can award points.
- No scrubbing/seek UI is exposed.
- Each member can earn a local campaign reward once.
- Authoritative balance is returned by the backend and applied immediately.
- `AD_REWARDED` appears in points history/source summary.
- External ad-network UI remains hidden while `rewarded_ads_network_v1.enabled=false`.
- Android minSdk is 24 for the supported `video_player` integration.
