# JOVX Member — Performance Local Typography v0.16.77

## Scope
Performance pass 6 only: remove runtime font resolution/fetch from the app startup and hot UI paths.

## Changes
- Removed the `google_fonts` runtime dependency.
- Theme typography now uses Flutter/platform-native local fonts and glyph fallback.
- Replaced direct IBM Plex Sans Arabic runtime calls in Home and premium bottom navigation with plain `TextStyle`.
- Preserved all font sizes, weights, colors, heights, and letter spacing values.
- No network request is needed to resolve typography on first launch or weak/offline connections.

## Important
This pass prioritizes deterministic offline performance. It does **not** embed or redistribute an IBM Plex font binary. Exact IBM Plex rendering can be restored later only from an explicitly supplied/licensed project font asset, without reintroducing runtime fetching.

## Version
`0.16.77+1677`
