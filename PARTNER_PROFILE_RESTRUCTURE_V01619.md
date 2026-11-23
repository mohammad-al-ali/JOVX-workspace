# JOVX Member v0.16.19 — Partner Profile Restructure RC

Base lineage: `JOVX-Flutter-v0.16.17-Partner-Details-Polish-Official.zip` → v0.16.18 Partner Value Experience RC → this v0.16.19 restructure.

## Scope

Partner discovery and partner details only. No Backend, API, Supabase schema, authentication, membership, checkout, rewards, or transaction logic changes.

## Partner details restructure

- Removed the standalone AppBar from Partner Details.
- Back and Favorite are now compact overlay actions inside the Hero image.
- Reduced Hero image height to 178 logical px and tightened its information footer.
- Partner subtitle now prefers a useful short business descriptor instead of exposing a broad internal category such as `التسوق` when a better descriptor exists.
- Partner location is kept as secondary metadata when available.
- Unified the details fallback image language with Partner Grid: warm ivory/green surface, category icon, forest + gold identity.
- The member-value block is now a compact value strip: total savings + operations + last completed activity date.
- Weak/short repeated descriptions no longer create a standalone About card. `لمحة سريعة` only appears for substantial descriptions.
- Section rhythm was tightened to reduce vertical dead space.

## Discounts

- Discount cards are more compact and no longer repeat the same percentage in both the value badge and the offer sentence.
- Example: `خصم 20% على الفاتورة في الفرعين` renders as `20%` + `على الفاتورة في الفرعين`.
- Cash-style offers can expose their monetary value, e.g. `خصم 5$ على علبة الزيت` renders as `5$` + `على علبة الزيت`.
- Empty generic discount copy falls back to the concise `على الفاتورة` instead of technical/member-system filler.
- Existing offer conditions remain visible: branch, minimum bill, saving cap, usage limit, expiry.

## Partner Grid

- Kept the approved two-column Grid architecture.
- Reduced card main extent slightly (168 → 162 on two-column layouts) without changing the grid concept.
- Image area tightened from 94 → 92.
- The existing member statistic is displayed as a deliberate green-soft operations pill when > 0.
- Zero operations stay hidden.
- Business subtitle uses the same profile subtitle rule as Partner Details for consistency.

## Copy changes

- `عن الشريك` → `لمحة سريعة` (only when meaningful content exists).
- `الوصول والتواصل` → `التواصل والوصول`.
- Internal/broad category copy is no longer preferred over a useful partner descriptor.

## Validation added

`test/partner_experience_polish_test.dart` now covers:
- short business descriptor → profile subtitle;
- short descriptor does not create a duplicate About section;
- long description remains eligible for `لمحة سريعة`;
- percentage offer title de-duplication;
- cash offer value/title extraction;
- existing operation Arabic labels remain covered.

## Environment note

Flutter/Dart SDK is not installed in this execution environment. Structural delimiter checks were run on all modified Dart files, but `flutter analyze` and `flutter test` must be run on the normal JOVX Flutter build machine before promotion from RC to Official.
