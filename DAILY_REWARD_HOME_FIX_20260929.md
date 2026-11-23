# Daily reward and home review — 2026-09-29

## App changes
- Home revision includes authoritative points and experience/favorites.
- Load favorites on home entry and refresh them on pull-to-refresh.
- Refresh the points wallet from its API after successful reveal and on home refresh.
- Reject stale wallet responses after a newer request, logout, or account switch.
- Redesign the daily reward home card with a clear action and readable state.
- Fit the scratch surface to available height, show progress, retry failed confirmation,
  and announce credit only after the server confirms reveal.

## Backend changes applied
- Corrected the active reward named `10 نقاط` from 1010 to 10 public points.
- Updated DAILY_SCRATCH to the points V2 ledger: 10 public points = 100 internal units.
- Daily rewards use their own existing enabled switch. Other promotional points stay disabled.
- Confirm a ledger credit exists before marking a points reward revealed.
- Preserve ownership checks, row locking, and service-role-only execution.
- Repaired one already-revealed claim from today that had no ledger entry. It remains used today.

## Executed verification
Rollback-only SQL test on the configured JOVX backend succeeded:
- reserve and reveal succeeded;
- exactly one ledger row, 10 public points;
- repeated reveal did not credit again;
- repeated reservation returned the same claim;
- status reports already played;
- all test writes were rolled back.

After the separate corrective transaction: 1 real revealed claim today, 1 credit row,
10 public points, 0 missing credits. No historical bulk backfill was performed.
Checked function ACLs: member/anon execution of reveal remains denied; service role allowed.
Security advisor also lists existing issues outside this change; it is not an all-clear audit.

## Remaining verification
Flutter/Dart SDK is unavailable in the authoring environment. Widget tests were added
for scratch completion and authoritative wallet refresh but were not executed here.
Phone install, visual review, and touch behavior remain to verify.

## Next agreed section
My Orders / order processing, replacing Partners as the next review topic.
