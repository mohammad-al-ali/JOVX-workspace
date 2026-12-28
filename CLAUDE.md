# JOVX workspace

Loyalty / membership / partner-store platform. One monorepo (so cloud and local sessions see everything together):

| Folder | What | Stack |
|---|---|---|
| `JOVX-backend/` | **Target** server. All business logic lives here. | Java 21, Spring Boot, Spring Modulith, Spring Security (JWT), PostgreSQL, Flyway |
| `JOVX-Member/` | Member + partner + courier mobile app | Flutter (Android first) |
| `JOVX-Admin/` | Staff/admin mobile app | Flutter |
| `jovx_api_client/` | Dart client **generated** from the backend's OpenAPI contract + shared auth/refresh/error runtime | Dart (path dependency of both apps) |
| `jovx_image_upload/` | The one "pick, crop, preview, confirm" flow for every picture either app uploads | Flutter package (path dependency of both apps) |
| `jovx_scanner/` | The one camera screen that reads a code (card barcode or QR) in both apps | Flutter package (path dependency of both apps) |

Launch Claude Code from the repository root so shared rules, agents and docs load (locally and in cloud sessions: see `docs/cloud.md`).
Project-specific rules are in each project's own `CLAUDE.md`.

## The mission (read this first)

The Flutter apps were vibe-coded and talk to **Supabase** (Edge Functions, `/rest/v1/rpc`, Auth, Storage).
We are **replacing Supabase completely** with the Spring backend, one feature at a time (strangler pattern),
while refactoring the Flutter code to SOLID / clean layers. See:

- `docs/migration-map.md` — what is migrated, what is next. **Update it in the same change as the work.**
- `docs/architecture.md` — target architecture and layer rules.
- `docs/adr/` — decisions already made. Do not re-open them without the user.
- `docs/cloud.md` — working from other devices / cloud sessions, and what a cloud session cannot do.

## Hard rules

1. **No new business logic in Flutter.** Rules, pricing, points, stock, permissions, state machines go in Spring.
2. **No new Supabase calls.** Existing ones are removed only as part of migrating that feature (see the map).
3. **Never edit an applied Flyway migration** (`JOVX-backend/src/main/resources/db/postgresql/V*.sql`). Add a new `V<n+1>__name.sql`.
4. **No secrets in code or git.** (The Supabase URL/key currently hardcoded in `*_config.dart` is legacy; it disappears with Supabase.)
5. **One feature per change.** Small, reviewable, reversible. Work on a branch; never commit to `main` directly.
6. **Tests with the change.** Backend: unit + integration test. Flutter: unit tests for controllers/repositories.
7. **Leave `_archive/` alone.** It holds old AI session notes and build logs. They are stale and often wrong. Do not read or cite them.
8. Legacy Supabase artifacts (`backend-update/`, `backend_snapshots/`, `backend_migrations/`, `supabase/`, `backend/`) are
   **reference material for porting logic**, not code to extend. `V1..V17` in `backend_migrations` already exist in the backend repo.

## Definition of done for a migrated feature

Spring endpoint + tests + OpenAPI entry → Flutter repository switched to the API client → old Supabase call deleted →
`docs/migration-map.md` row updated → `flutter analyze`, `flutter test`, `mvn test` green.

## Language

Code, identifiers, commits and docs: English. User-facing app strings: Arabic (RTL) via the localization layer, never inline in widgets.
The owner communicates in Arabic and English; answer in the language they used.
