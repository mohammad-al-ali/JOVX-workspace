# Home V2 Data Polish — v0.16.85

Built on `JOVX-Flutter-v0.16.84-Home-V2-Refined-Hierarchy-RC.zip`.

## Changes

- Fixed duplicate rows in “أين ذهب توفيرك؟” by normalizing legacy Arabic category spellings, whitespace, invisible Unicode marks, and common category aliases before aggregation.
- The visible category breakdown now uses one row per canonical category and allocates percentages so the displayed rows total exactly 100%.
- Simplified Abu Watan insight copy so it names the member's strongest savings category without repeating a noisy `100%` statistic in the sentence.
- Added a visible profile-avatar fallback icon during loading and on image failure, preventing the blank white circle state.
- Renamed the hero mini-stat to “أعلى شريك توفيرًا” for clearer meaning.
- Improved the best-opportunity image fallback with a branded category-aware visual instead of a generic empty-looking placeholder; real partner images remain preferred whenever available.
- Preserved the v0.16.84 Home hierarchy and routing with no added navigation duplication.

## Data integrity

- Only confirmed, non-reversed, positive savings transactions contribute to the Home breakdown.
- Category aliases are merged only for presentation/aggregation; source transaction records are not modified.
- No fake savings values, partner images, or offer data are introduced.
