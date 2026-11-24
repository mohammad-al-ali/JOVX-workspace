# JOVX Member — Login Keyboard Fix v0.16.41

## Scope
Keyboard-safety polish for the member login screen only. Authentication logic and all existing entry flows remain unchanged.

## Changes
- Added an explicit `ScrollController` for the login page.
- Automatically reveals the primary login action whenever the member ID or PIN field receives focus.
- Waits for the keyboard transition, then scrolls the login button into the visible viewport.
- Keeps the focused credential fields and the primary action usable without manual dragging on common Android keyboard heights.
- Slightly compresses the brand/header spacing while the keyboard is visible instead of shrinking the whole design permanently.
- Keeps `resizeToAvoidBottomInset` enabled explicitly.
- Preserved PIN recovery, card scanning, family, guest, partner and courier flows.
- Bumped app version to `0.16.41+1641`.
