# JOVX Member v0.17.20 — Home Assistant Removal

Version: `0.17.20+1720`

## Scope
- Remove the personal-assistant card from Home only.
- Preserve the Personal Assistant feature, settings screen, selected character, assets, repository, and backend integration for future use outside Home.
- Stop Home from loading/tracking assistant messages and impressions.
- Keep JOVX Ads Home Spotlight in its current position.
- Replace the fixed Home page height with a minimum-height constraint so dynamic ad content can extend naturally without `BOTTOM OVERFLOWED` errors.

## Preserved
- Member/Partner role flows.
- Personal Assistant system and profile settings.
- Ads tracking and controlled-launch behavior.
- Currency 100:1 contract.
- Android/Firebase configuration.

## Validation limits
Static source/package validation only in this environment. Flutter/Dart build tooling and physical-device validation are not claimed.
