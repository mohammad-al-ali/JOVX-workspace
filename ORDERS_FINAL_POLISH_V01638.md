# JOVX v0.16.38 — Orders Final Polish

Release-candidate presentation pass for Member > My Orders.

## What changed
- Added an orders summary for active, completed, and cancelled orders.
- Added filters: all / active / completed / cancelled.
- Preserved full tracking detail only for active orders in the main list.
- Collapsed completed and cancelled history into compact cards.
- Historical cards open a dedicated bottom-sheet detail view.
- Cancelled orders no longer render the full progress strip.
- Kept delivery tracking, delivery code, savings, points, payment, cancellation, and backend logic unchanged.
- Kept newest-first ordering from the existing member-store API.

## Safety / scope
Presentation-only refactor. No Supabase schema, RPC, Edge Function, order lifecycle, stock, payment, points, savings, or delivery logic was modified.
