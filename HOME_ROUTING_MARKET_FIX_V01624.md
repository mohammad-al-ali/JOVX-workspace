# JOVX v0.16.24 — Home Routing + Live Market Fix

- Home quick actions now switch the AppShell tab instead of pushing tab-body screens as standalone routes.
  - وفّر -> Partners tab (index 1)
  - تسوّق -> Store tab (index 2)
  - الجوائز -> My Rewards route
- This removes the "No Material widget found" crash caused by opening PartnersScreen outside the shell Scaffold/Material tree.
- Added HomeMarketRepository:
  - Hasakah live temperature via Open-Meteo.
  - Syrian USD market rate via LiraScope public API.
  - 21k gold from the gold API when supplied directly; otherwise computed from gold ounce USD x Syrian USD market rate.
  - 30-minute local cache using SharedPreferences.
  - Individual source failure isolation; unavailable metrics show a dash rather than fake hardcoded data.
- Pull-to-refresh now refreshes market pulse too.
- Market widget temperature accepts null and renders an unavailable state safely.

Validation note: Flutter SDK is not installed in this workspace, so flutter analyze/test/build were not available here. Structural syntax checks and source inspection were performed.
