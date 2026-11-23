# JOVX Member v0.16.43 — Card Activation Final Polish

- Rebuilt the physical-card scanner presentation without changing CardRepository, activation logic, or backend contracts.
- App bar title changed to `تفعيل بطاقة JOVX`.
- Camera area now has a compact premium scanning frame, gold corner markers, clear in-camera guidance, torch toggle, and camera-switch action.
- Added a structured busy overlay while a scanned value is being verified.
- Manual card-code entry moved into a bottom SafeArea so it stays clear of Android system navigation and remains usable with the keyboard.
- Manual entry supports submit-from-keyboard and a clear verification action.
- Scanner errors are surfaced as a compact error panel instead of replacing the whole lower instruction area.
- Preserved `MobileScanner`, `_scanValue`, repository checks, profile/PIN/recovery flows, and all backend behavior.
- Version bumped to `0.16.43+1643`.
