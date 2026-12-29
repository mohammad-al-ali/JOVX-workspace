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
- New texts are keys in `lib/l10n/app_ar.arb` read through `jovxL10n` (see `../docs/localization.md`).
- Do not read or edit: `_archive/`, `backend-update/`, `backend_snapshots/`, `backend_migrations/`, `supabase/`, `backend_tests/` (legacy porting reference only).
- Release/gate scripts in the root (`*.ps1`, `*.bat`) are Windows helpers; don't delete without asking.

## Commands

```powershell
flutter pub get
flutter analyze
flutter test
flutter run            # Android device/emulator
```
