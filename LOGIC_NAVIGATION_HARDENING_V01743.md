# JOVX Member v0.17.43 — Logic & Navigation Hardening

Scope: logic/navigation hardening only. No backend contract changes and no visual redesign.

- Synced runtime/build/release metadata to `0.17.43+1743`.
- Introduced one shared `JovxStoreController` per app session so Store/Home/Partner/Push paths share cart, favorites, orders and local store state.
- Replaced dead `onRequireLogin` callbacks with a real member-login gate.
- Gated Rewards ad destinations and Dukkan Al Hara for guests before entering member-only flows.
- Removed the active Personal Assistant (Nasef/Abu Watan) selection route from Profile; dormant compatibility code remains unreachable for legacy data safety.
- Removed courier wording from Member login choices because courier has a separate app.
- Partner favorite failures now surface a user-visible error instead of failing silently.

Validation in this environment is static/source-level because Flutter/Dart SDK is not installed.
