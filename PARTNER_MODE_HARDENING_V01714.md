# JOVX Member — Partner Mode Hardening v0.17.14

Current: v0.17.14+1714

Scope:
- Legacy partner PIN migration: old `legacy` accounts must establish a new permanent 6-digit PIN before a partner session is returned.
- Partner scanner privacy polish: camera-captured credentials are no longer copied into the manual field or displayed back on screen.
- Manual scan fallback moved behind a collapsed fallback section.
- Partner dashboard compact refresh/action polish; no changes to transaction accounting.
- Smart Merchant review explicitly remains Draft-only; no automatic publishing.
- Removed obsolete client call for unsupported `bulk_accept_ready`; supported bulk review continues through `bulk_accept_reviewed`.
- Release/preinstall version gates aligned to 0.17.14+1714.

Backend contracts preserved:
- partner verify -> quote -> transaction -> reversal endpoints unchanged.
- transaction idempotency, savings, points and reversal accounting unchanged.
- only login/PIN migration behavior changes for accounts whose app metadata state is `legacy`.
