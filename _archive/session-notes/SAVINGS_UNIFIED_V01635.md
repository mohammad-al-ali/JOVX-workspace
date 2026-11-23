# JOVX Member v0.16.35 — Unified Savings

This pass makes the member value/savings screen consistent across both realized savings sources.

## What changed
- `member-savings` Edge Function upgraded to v4.
- Realized partner discounts and completed Store savings are merged into one history.
- Main total remains the membership balance source of truth.
- Hero metrics now show total saving operations and combined pre-discount value.
- Source breakdown shows Partner savings vs Store savings.
- "This month" now includes both Partner and completed Store savings.
- Recovery card uses a human-friendly multiplier after membership value is recovered (for example `8.6×`) instead of an oversized percentage.
- Partner ranking is explicitly labeled as the top saving partner.
- Savings history filters are now: All / Partners / Store.
- Store history entries show order reference and Store-specific details including delivery when applicable.

## Backend behavior
Only completed Store orders with realized positive savings are included. Cancelled or in-progress orders do not increase savings history or monthly savings.

## Safety
No membership balances, points, order state transitions, partner transactions, or Store order calculations were mutated by this pass.
