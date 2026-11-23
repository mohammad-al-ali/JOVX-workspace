# JOVX Admin v0.12.51+172 — Device UAT Polish

## Scope

This candidate consolidates the visual and usability defects found during the
full Android device walkthrough of Admin v0.12.50. It intentionally leaves API,
repository, backend migration, authorization, and financial behavior unchanged.

## Corrections

- Replaced clipped horizontal status/filter rows with wrapping filter layouts
  in Operations, Members, Membership Review, Partners, and Audit.
- Removed the redundant second search action from the Members list.
- Isolated member numbers and phone numbers as LTR text to prevent misplaced
  plus signs in RTL cards.
- Reworked prefilled Partner dialog labels so category and discount no longer
  collide with adjacent input borders.
- Increased the Dukan metric grid height and tightened the shared metric card
  so long two-line labels do not overflow.
- Split store price and stock metadata across deliberate lines.
- Removed duplicate floating create actions from Scan & Win; each tab now has
  one in-content create action.
- Clarified the multi-prize quantity field as `عدد الفائزين` with helper text
  and added safe vertical spacing between fields.
- Added singular/dual/plural wording for the Programs attention headline.
- Added singular/dual/plural wording for account-deletion counts.
- Added local search and status filters to Notifications campaigns.
- Balanced the Ads summary as four equal tiles plus one full-width points tile.
- Localized the observed store-suborder and support audit actions and their
  entity types; technical identifiers and raw actions are now single-line LTR
  secondary details.

## Device verification completed on v0.12.50

- Offline refresh preserved the last successful snapshot and exposed a stale
  connection state without logout or crash.
- Reconnection refresh restored the synchronized state.

## Remaining release gate

The Linux work environment does not contain Flutter/Dart, so `dart format`,
`flutter analyze`, and `flutter test` must be executed on the Windows Flutter
workstation before this candidate can be promoted to Official.
