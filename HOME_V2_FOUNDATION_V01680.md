# JOVX Home V2 Foundation — v0.16.80 RC

## Goal
Rebuild Home around one primary question: **كم وفّرت عائلتك؟**

## Implemented
- New savings-first Home composition using `CustomScrollView` + Slivers.
- Gold JOVX header with profile and notification access.
- Family savings hero using real `family_total_savings` when available, with member savings as instant fallback.
- Monthly savings and monthly transaction count from the existing savings endpoint; loaded after first frame so Home is not blocked.
- Approved Abu Watan visual asset integrated locally from the accepted mascot direction.
- Local rules-based Abu Watan message using real monthly savings and best available partner offer. No open-ended AI call in this RC.
- “أين ذهب توفيرك؟” aggregates actual savings transactions and shows the top three partners with cached partner images.
- “أفضل فرصة اليوم” uses the current catalog's best discount and cached partner imagery.
- Four quick actions: Partners, Store, Rewards, Card.
- Old Home market pulse / ad carousel / daily-reward stack / mission preview are removed from the visible Home V2 composition to keep the screen focused and lighter.
- Pull-to-refresh updates member, catalog, and savings data in parallel.

## Data / backend
No backend schema or endpoint changes were made. This RC reuses existing member, catalog, notifications, and savings APIs.

## Safety / performance
- Hero can paint immediately from cached member/catalog state.
- Rich savings data is fetched after the first frame and never blocks Home.
- Partner images use the existing persistent image cache.
- Abu Watan artwork is bundled as a local asset; no network fetch is required.

## Version
`0.16.80+1680`

## Test focus
1. Cold-open Home.
2. Confirm savings hero paints immediately.
3. Wait for monthly/top-partner savings data to appear.
4. Test profile, notifications, savings details, top partner, best offer, and four quick actions.
5. Pull-to-refresh.
6. Verify layout on narrow Android screens and larger devices.
