# JOVX Member v0.16.92 — Home Assistant Cutout Precision

## Source
- Based directly on `JOVX-Flutter-v0.16.91-Home-Minimal-Assistant-RC.zip` from `/JOVX/Official/`.

## Home composition
- Keeps the minimal Home composition introduced in v0.16.91:
  1. JOVX header
  2. Household savings hero
  3. Monthly savings / points mini stats
  4. Personal assistant card
  5. Bottom navigation
- `أين ذهب توفيرك؟` remains removed from Home.
- `أفضل فرصة اليوم` remains removed from Home.

## Abu Watan portrait
- Added `assets/personal_assistant/abu_watan_cutout.png` with a transparent background.
- Removed the old cream/green portrait background from the Home assistant composition.
- Abu Watan now overlaps the card as a clean character cutout instead of sitting inside a framed image tile.
- The portrait is rendered responsively to preserve message room on narrow phones.
- Nasef keeps the existing framed portrait treatment so his non-transparent source asset is not degraded.

## Home sizing / rhythm
- Header height reduced from 72 to 68.
- Savings hero vertical padding and inter-element gaps tightened.
- Main savings number reduced slightly while remaining the strongest visual element.
- Mini-stat pills standardized to 50 px height.
- Hero-to-assistant spacing reduced from 42 px to 28 px, leaving a controlled visual gap above the overlapping portrait.
- Assistant block reduced from 198 px to 178 px.
- Assistant type size and padding rebalanced to retain up to four useful lines without creating a large empty card.
- Outer Home top/bottom spacing tightened for a shorter, more deliberate composition.

## Assistant content protection
- Obvious development placeholders such as `تجربة ٢`, `تجربة 2`, and simple `test` variants are no longer surfaced on Home.
- When a placeholder is detected, Home falls back to the existing data-driven local assistant message.

## Scope / safety
- No Supabase schema changes.
- No savings calculation changes.
- No points calculation changes.
- No navigation changes outside the Home assistant presentation.
