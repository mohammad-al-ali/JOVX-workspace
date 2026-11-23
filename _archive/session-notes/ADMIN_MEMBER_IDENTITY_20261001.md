# Admin visual alignment — 2026-10-01

Admin adopts the Member palette: near-white beige #FAF7F0, evergreen #0F3D32, mint #C9F1E6 and warm gold #E4A93A. Buttons keep dark green for white-label contrast; status colors remain distinct.

IBM Plex Sans Arabic and Latin fonts are bundled locally (100–700, legacy 800/900 explicitly mapped to Bold). Theme, fields, navigation, tabs, chips and button labels use IBM without a network font fetch.

A shared AdminBrandPanel replaces repeated green hero backgrounds on Dashboard, Members, Commerce, Operations, More, the existing delivery screen and reusable AdminHero. Login uses the same panel. Each panel has one low-opacity mark; it grows with content and ignores decorative pointer/semantic events. Header role badges wrap at narrow widths.

Validation: Dart tree-sitter syntax and local import/part resolution passed. Font YAML and repository blob coverage verified. No business logic or permission changes; Member source and launcher art are untouched by this change. Flutter SDK is unavailable here, so analyzer, APK build and device rendering remain unverified. Test login, all Admin tabs, grocery forms and enlarged font size on device before release.
