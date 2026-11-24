# JOVX-Admin (Flutter)

Staff/admin app. Part of the JOVX workspace — read `../CLAUDE.md`, `../docs/architecture.md`, `../docs/migration-map.md` first.

## State of the code (honest)

~98 Dart files, ~30k lines. Layout is `lib/{core,data,features,widgets}` with **one** repository (`lib/data/admin_repository.dart`, 1.5k lines)
doing everything, and a few 1.5–1.9k-line screens (`grocery_admin_screen`, `partners_screen`, `daily_rewards_admin_screen`).
Networking goes through `lib/core/network/admin_api.dart` to Supabase edge functions (`admin-*`). Config in `lib/core/config/admin_config.dart`.

## Target

Same as Member: Riverpod, go_router, freezed, feature-first `presentation/domain/data`, generated `jovx_api_client`.
Split `admin_repository.dart` into one repository per feature as each feature migrates.

## Rules for changes here

- Authorization decisions belong to the server. `core/access/admin_capabilities.dart` may only hide UI; Spring must enforce.
- No new Supabase calls. Migrate the feature (`../docs/migration-map.md`).
- One feature per change; keep screens under ~300 lines per file by extracting widgets and a controller.
- Do not read or edit: `_archive/`, `backend/`, `backend-update/`, `backend_snapshots/` (legacy porting reference only).

## Commands

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```
