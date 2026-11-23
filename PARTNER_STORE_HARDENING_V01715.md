# JOVX Member — Partner Store Hardening v0.17.15

Current: `0.17.15+1715`

## Scope
- Partner Store and Smart Merchant only.
- No accounting, discount, QR, delivery state-machine, Firebase, or Android contract changes.

## Fixes
- Partner Store Edge Function upgraded in-place to `partner-store v8`.
- No-op product saves no longer demote a published product back to Draft.
- Clearing Member Price now persists `null` correctly.
- Partner product editor preserves existing fulfillment mode and delivery fee when those controls are not exposed in the editor.
- Product review language now explicitly distinguishes Smart Merchant drafts from Admin publication review.
- Empty store state directs the partner to Smart Merchant or manual product creation.
- Product Draft is labeled `بانتظار مراجعة الإدارة`.
- Stale Smart Merchant tests updated to the current safe batch-review contract.

## Backend deployed
- `internal-partner-login v6` (from v0.17.14)
- `partner-first-login-pin v5` (from v0.17.14)
- `partner-store v8` (this release)

## Validation limits
Flutter/Dart/ADB are not installed in the container, so device build/analyze/test are not claimed. Static source validation and TypeScript syntax validation are performed before packaging.
