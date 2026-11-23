# JOVX Member v0.17.35 Build Fix 2

Build-only hotfix on top of v0.17.34.

- Replaced `JovxShadows.soft` with stable baseline token `JovxShadows.card`.
- Replaced `JovxShadows.premium` with stable baseline token `JovxShadows.hero`.
- Kept the semantic aliases in `jovx_shadows.dart`, but shared chrome no longer depends on them.
- Synchronized app version metadata and Windows release/preinstall gates to `0.17.35+1735`.
- Added a regression test preventing `soft`/`premium` references from returning in V3 chrome.
- No business logic, backend contract, or feature behavior changed.

This package was statically audited in the generation environment; a real Android/Flutter compile must still be confirmed on the target machine.
