# JOVX Member v0.17.3 — State Machine Hardening

This RC closes pre-device state-machine blockers found against the live backend.

## Closed blockers
1. **Contact-me substitutions** — the live backend canonical waiting state is `proposed`; the old Member UI filtered for `pending_member`, so accept/reject controls never rendered. The UI now follows `proposed`.
2. **Member cancellation during substitution wait** — `awaiting_substitution` is now exposed as a cancellable state, matching the backend contract. The production reason is now `member_cancelled` instead of the stale test label.
3. **Courier failure before pickup** — the shared backend requeues Store and Grocery delivery assignments instead of cancelling the customer order. The declining courier is taken offline.
4. **Reassignment loop guard** — manual courier requeues respect `max_reassignments`; once the configured limit is reached the job is marked `attention` for Admin instead of cycling indefinitely.
5. **Zero fulfillable grocery items** — if all items are removed/unavailable, the grocery order auto-cancels before packing, totals go to zero, reservations are released, and no delivery job is created.

## Live verification
- Store pre-pickup requeue rollback passed: job returned to `pending_assignment`, Store suborder remained `ready`, fulfillment returned to `pending`, courier became `offline`.
- Reassignment-limit rollback passed both below-limit and at-limit branches.
- All-items-unavailable Grocery rollback passed: order `cancelled`, total `0`, stock restored, no delivery job.
- `contact_me` smoke rollback passed: `proposed` -> member accept -> `applied`, with no persisted test order.
- Production Hold remained intact after rollback tests.

Physical Flutter/Android build is not claimed in this environment because Flutter/Dart tooling is unavailable.
