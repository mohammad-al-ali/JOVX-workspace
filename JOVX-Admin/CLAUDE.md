# JOVX-Admin (Flutter)

Staff/admin app. Part of the JOVX workspace — read `../CLAUDE.md`, `../docs/architecture.md`, `../docs/migration-map.md` first.

## State of the code (honest)

~200 Dart files, ~41k lines. Layout is `lib/{core,data,features,widgets}`. Migrated features live in their own
`features/<feature>/{domain,data,presentation}` and call Spring through the generated `jovx_api_client`
(`core/network/api_providers.dart`). The rest still goes through the legacy `lib/data/admin_repository.dart` (1.4k lines)
and `lib/core/network/admin_api.dart` to Supabase edge functions (`admin-*`). A few screens are still 1.2-1.9k lines
(`grocery_admin_screen`, `partners_screen`, `daily_rewards_admin_screen`, `rewards_admin_screen`, `store_admin_screen`).
Config in `lib/core/config/admin_config.dart`.

## Target

Same as Member: Riverpod, go_router, freezed, feature-first `presentation/domain/data`, generated `jovx_api_client`.
Split `admin_repository.dart` into one repository per feature as each feature migrates.

## Rules for changes here

- Authorization decisions belong to the server. `core/access/admin_capabilities.dart` may only hide UI; Spring must enforce.
- No new Supabase calls. Migrate the feature (`../docs/migration-map.md`).
- One feature per change; keep screens under ~300 lines per file by extracting widgets and a controller.
- Do not read or edit: `_archive/`, `backend/`, `backend-update/`, `backend_snapshots/` (legacy porting reference only).

## UI rules

One template for every screen; the foundation is `lib/core/theme/admin_tokens.dart` and the shared widgets in `lib/widgets/`.

| Need | Use |
|---|---|
| Page frame (title, actions, body, pull-to-refresh, bottom area) | `AdminPageScaffold` |
| Full-view loading | `AdminLoadingView` |
| Full-view load failure with retry | `AdminErrorView(message, onRetry)` (label «إعادة المحاولة») |
| Action failure or success (save, delete, send) | `showAdminSnack` (`error: true` for failures) |
| Empty list | `EmptyState` |
| Destructive or irreversible confirmation | `confirmAdmin` (cancel label «إلغاء») |
| Pagination | `AdminPager` (previous / page number / next) |
| Status badge | `AdminStatusChip` |
| Filters | `AdminFilterStrip` |

- Do not hand-build a scaffold body state, a confirm `AlertDialog`, a retry button or a pager; if the shared widget lacks something, extend it in its own change.
- No literal colours (`Colors.*`, `Color(0x...)`), font sizes, radii or spacing outside `AdminPalette`, `AdminText`, `AdminRadius` and `AdminSpace`. Add a token when a value is missing.
- Use `EdgeInsetsDirectional` / `AlignmentDirectional`; the app is RTL. Interactive targets are at least 48 logical pixels.
- User-facing strings live in `features/<feature>/presentation/<feature>_strings.dart` as `abstract final class XStrings { static const ... }` (pattern: `features/store_locations/presentation/store_locations_strings.dart`), never inline in widgets. Words every screen needs live in `AdminCommonStrings`.
- New state is a Riverpod `Notifier` (pattern: `features/support`), not `setState` over a repository or a new `ChangeNotifier`.
- Dates, numbers and money go through `core/utils/admin_utils.dart` (`money`, `dateText`, `dateTimeText`, `number`); never format them by hand.
- Reference screen: `features/store_locations/presentation/store_locations_screen.dart`.

### Glossary (owner decisions, 2026-12-14)

- «عضو» is the membership holder. Never زبون, مستخدم or عميل.
- «كود» is every code. Never رمز.
- «شريك» is the business; «متجر» is each of its selling locations. Never فرع, محل or تاجر.
- Currency is «ل.س».
- Sections are named «الأعضاء», «الشركاء والمتجر» and «السجلات».

## Commands

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```
