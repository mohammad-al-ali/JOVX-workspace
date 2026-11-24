# JOVX Member 0.17.29 — Home V3 Final RC

## Approved visual implementation
- Hero rebuilt around personal value + membership status ring.
- Membership ring uses a restrained Warm Accent segment; the ring is not presented as exact calendar progress.
- Added real `monthSavings` from the existing HomeSavingsSnapshot.
- Home currency display standardized to `SYP`; UI copy across Member was also normalized from `ل.س` to `SYP` (display strings only).
- `قريب منك` is now the second Home section. It requires real location and real branch coordinates; no fake/highest-discount fallback is labeled as nearby.
- If location is unavailable, Home shows an explicit location CTA.
- Daily reward moved below Nearby and restyled to match the approved compact mint/evergreen visual.
- No backend contract, repository behavior, ledger math, points rules, ads logic, or membership logic changed.
