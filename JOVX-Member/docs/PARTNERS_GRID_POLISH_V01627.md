# JOVX Member v0.16.27 — Partners Grid Polish

Release-candidate polish pass for the Partners screen, based on v0.16.26.

## Changes
- Keeps partner identity de-duplication from v0.16.26.
- Keeps stable Supabase-hosted partner image behavior from v0.16.26.
- On two-column layouts with an odd result count, the final partner card is centered instead of leaving a visually heavy half-empty final row.
- Preserves the same card width for the centered final card so no partner receives artificial visual priority merely because of list parity.
- Slightly increases card height and reduces image height to give long Arabic partner names safer text room.
- Tightens title/subtitle typography and line-height while keeping ellipsis protection.
- One-column layouts continue to render normally.

## Deferred
- Missing real partner images remain intentionally on the clean category fallback until verified images are uploaded to Supabase.
- No partner ordering, discounts, favorites, map logic, backend schema, or business rules were changed.
