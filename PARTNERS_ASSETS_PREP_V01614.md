# JOVX v0.16.14 — Partners Assets Prep

- Fixed RTL rendering for conditional discount badges: `حتى 20%` is built from separate RTL/LTR pieces to avoid order inversion.
- Removed open/closed status from partner grid cards until verified opening-hours data is supplied.
- Distance remains visible only when real coordinates/location data are available.
- Cleared unverified partner opening-hours values on the backend so the app no longer publishes guessed business hours.
- Kept the current compact two-column grid and category discovery architecture unchanged.
- Real partner cover photos remain a data/asset task; current network images are preserved where present and category fallbacks remain for missing images.
