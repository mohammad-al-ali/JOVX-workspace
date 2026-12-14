# JOVX-Member (Flutter)

Member / partner / courier app. Part of the JOVX workspace — read `../CLAUDE.md`, `../docs/architecture.md`, `../docs/migration-map.md` first.

## State of the code (honest)

~173 Dart files, ~54k lines. Features under `lib/features/<name>/{data,domain,presentation}` already exist (good start),
but screens are huge (`partner_details_screen.dart` 2.7k lines), state is `setState` + a few `ChangeNotifier`s,
and networking goes through `lib/core/network/jovx_api.dart` to **Supabase** (edge functions + `/rest/v1/rpc` + Auth refresh).
Slugs are listed in `lib/core/network/jovx_endpoints.dart` — that file is effectively the migration checklist for this app.

## Target

Riverpod + go_router + freezed, repositories behind interfaces, calls only through the generated `jovx_api_client` (ADR 0002/0003).

## Rules for changes here

- When touching a feature: split the screen (widgets + controller), put data access behind a repository interface, add tests. Don't refactor unrelated features.
- No new `JovxEndpoints` entries and no new Supabase calls. Migrate the feature instead (`../docs/migration-map.md`).
- No `http`/JSON parsing inside widgets. No hardcoded Arabic strings in widgets; use the localization layer.
- Do not read or edit: `_archive/`, `backend-update/`, `backend_snapshots/`, `backend_migrations/`, `supabase/`, `backend_tests/` (legacy porting reference only).
- Release/gate scripts in the root (`*.ps1`, `*.bat`) are Windows helpers; don't delete without asking.

## UI conventions

- A page opened with `Navigator.push` uses the themed `AppBar`.
- Loading, empty and error states use `JovxSkeletonBar`, `JovxEmptyState` and `JovxErrorState`. No new ad hoc `cloud_off` / `error_outline` cards.
- Feedback goes through `showJovxSnack` and `showJovxConfirm`; bottom sheets through `showJovxSheet` (it adds the drag handle, safe area and keyboard inset: do not add them again).
- Colours, type, spacing, radii and shadows come only from `core/design` (`JovxColors`, `JovxTypography`, `JovxSpacing`, `JovxRadii`). No raw `Color(0x...)` in a feature.
- A tappable control is at least `JovxComponentMetrics.touchTarget` (48) in touch area; wrap a smaller one in `JovxMinTapTarget`.
- Text comes only from `core/localization/*_strings.dart`. Use `EdgeInsetsDirectional`, `AlignmentDirectional` and `start`/`end`, never `left`/`right`. The signed-in app is RTL: "forward" is `Icons.chevron_right` (Flutter mirrors it), not `chevron_left`.

## Commands

```powershell
flutter pub get
flutter analyze
flutter test
flutter run            # Android device/emulator
```
