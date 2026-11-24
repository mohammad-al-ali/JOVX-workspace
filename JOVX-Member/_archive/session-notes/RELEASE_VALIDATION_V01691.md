# Release validation — v0.16.91

- Source version: `0.16.91+1691`
- Dart structural delimiter check: PASS across the project.
- Relative Dart import existence check: PASS.
- Literal asset existence check: PASS.
- `pubspec.yaml` parse: PASS.
- Home composition contract: PASS.
  - `HomeV2SavingsBreakdown` is no longer mounted on Home.
  - `HomeV2BestOpportunity` is no longer mounted on Home.
  - Savings hero remains mounted.
  - Personal assistant remains mounted.
- Personal assistant assets remain bundled.
- No backend/Supabase change was required for this Home-only visual pass.

## Visual changes
- Removed **أين ذهب توفيرك؟** from Home.
- Removed **أفضل فرصة اليوم** from Home.
- Rebalanced Home gutters, hero typography, stat pills and vertical rhythm.
- Enlarged the assistant block and portrait presence, with stronger character overlap above the card.
- Increased message capacity to reduce unnecessary ellipsis.

## Environment limitation
The working environment does not include Flutter/Dart SDK, therefore `flutter analyze`, Android compilation and device UI execution could not be run here. This package remains **RC** until it passes the normal device build/test.
