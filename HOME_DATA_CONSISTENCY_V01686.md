# JOVX Member v0.16.86 — Home Data Consistency

## Scope
Home savings data only. Visual structure and navigation remain unchanged.

## Fixes
- Added one `HomeSavingsSnapshot` as the single source for the Home savings hero, operations, top partner, category breakdown, and Abu Watan insight.
- Removed the independent `MemberSnapshot.savings` fallback from Home so a cached balance can no longer appear beside empty activity details.
- Confirmed activity count now comes from the savings summary first, with detail rows as a safe same-response fallback.
- A balance with no confirmed activity resolves to a real zero state instead of a contradictory Home state.
- Monthly savings are constrained to the same coherent snapshot.
- Category aliases are normalized and merged before aggregation; shown percentages sum to exactly 100%.
- Added explicit loading, unavailable, zero-activity, details-unavailable, and stale-last-success states.
- Manual pull-to-refresh now refreshes member + catalog, then rebuilds the complete savings snapshot.
- A failed refresh keeps only the last successful in-memory savings snapshot and marks it as the last available data; no demo or independently cached balance is substituted.
- Savings rows now accept optional `category` / `partner_category` from the backend when present.

## Safety
- No Supabase schema changes.
- No transaction, points, rewards, store, partner, login, or navigation logic changed.
- No production data mutations.
