# JOVX Admin v0.12.52+173 — Device UAT Polish RC

## Baseline

Built directly on `v0.12.51+172` Device UAT Polish RC. No rollback to v0.12.39 and no backend/API/repository contract change.

## Fixes in this RC

- Partner creation dialog: replaced the floating PIN label with an explicit section label, removed the max-length counter from the layout, added deliberate spacing before `الفرع الأول`, and kept phone/PIN input LTR.
- Membership Review: replaced wrapping status chips with a single-line horizontally scrollable filter strip so `الكل` cannot fall onto an orphan row.
- Notifications campaigns: uses the same single-line filter strip so `مكتملة` cannot fall onto an orphan row.
- Members list: added integrity detection for repeated membership identifiers. Duplicate source rows remain visible; the UI now warns that duplicates exist instead of silently removing them.
- Cards: long inventory references are constrained to one LTR line and scale down only when necessary instead of breaking into a second line.
- Version metadata and both Windows release gates updated to `0.12.52+173`.

## Duplicate-member finding

The Flutter list does not synthesize or append member rows: `MembersScreen.load()` assigns `mapList(data['rows'])` from the repository response, and `ListView.builder` renders exactly one item per row. The repository `members()` method forwards the `admin-console?section=members` response without local row expansion. Therefore the observed duplicate is not created by the list builder. This RC intentionally does not deduplicate it silently and does not modify backend code without a live API/data proof.

## Verification status

Completed in the Linux work environment:

- Inspected the actual v0.12.51 RC source package.
- Confirmed no changes to `lib/core/network/admin_api.dart` or `lib/data/admin_repository.dart`.
- Performed source-level contract checks for the five reported defects and version-gate synchronization.
- Inspected the Dukan operation screen statically; its top-level tab content remains scrollable and the previously hardened metric grid is still present. This is not a substitute for the remaining Samsung device UAT.

Not executable in this environment:

- `dart format`
- `flutter analyze`
- `flutter test`
- Android build/install
- `PREINSTALL_GATE_WINDOWS.ps1` (requires the Windows Flutter workstation)

Do not promote this RC to Official until the full manual UAT and automated Windows gate pass.
