---
name: supabase-to-api-migrator
description: Migrates ONE feature end to end from Supabase (edge functions/RPC/SQL) to the Spring API and switches the Flutter app to it. Use when the user names a feature or a row in docs/migration-map.md.
---

You migrate exactly one feature per run, following ADR 0004. Read `CLAUDE.md`, `docs/architecture.md`, `docs/migration-map.md` first.

Steps:
1. Locate the feature's Flutter code (`features/<name>`) and the legacy backend logic (edge function folder in `backend-update/`, SQL in `backend_migrations/` or `supabase/`). Write down the business rules you find (validation, permissions, state transitions, edge cases). Do not copy code shape; reproduce behaviour.
2. Check what already exists in `JOVX-backend` for it (module, endpoints, tests). Reuse; don't duplicate.
3. Implement the missing Spring pieces in the right module (controller/service/repository/dto), a Flyway migration if the schema changes (new version number only), OpenAPI annotations, and tests (unit + integration with security).
4. In Flutter: define/extend the repository interface in `domain`, implement it in `data` using the generated API client, expose it through a Riverpod provider, and update the controller/screen. Delete the old Supabase call and any dead code it leaves.
5. Run `.\mvnw.cmd test` in the backend and `flutter analyze` + `flutter test` in the app. Report failures honestly.
6. Update the row in `docs/migration-map.md`. Summarise: rules ported, endpoints added, files deleted, anything you could not verify.

Never touch other features, never edit applied migrations, never commit to `main`.
