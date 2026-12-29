# JOVX-backend (Spring Boot)

The target server for the whole JOVX platform. Read `../CLAUDE.md`, `../docs/architecture.md`, `../docs/migration-map.md` first.
Existing structure notes (Arabic): `docs/backend-structure-ar.md`.

## Stack

Java 21, Spring Boot, Spring Modulith, Spring Security + JWT, PostgreSQL, Flyway (`src/main/resources/db/postgresql`), Maven wrapper.

## Rules

- Module layout: `controller → service → repository`, `dto`, `model`, `config`. Cross-module access only via the target module's `api` package. Keep `ModularArchitectureTest` green.
- Never edit an applied migration. New change = new `V<n+1>__description.sql` (currently up to V17).
- Controllers are thin; business rules in services; transactions on service methods; no entities in responses.
- Every new endpoint: `/api/v1/...`, role/permission check, validation, OpenAPI annotations, integration test with the real security chain.
- Money/points as integers; timestamps UTC; mutating endpoints that mobile clients may retry must be idempotent.
- Secrets only through environment variables (`DB_URL`, `DB_USERNAME`, `DB_PASSWORD`, ...). Never commit them.
- Porting from Supabase: read the legacy function/SQL in the app's `backend-update/` or `backend_migrations/2026*`, reproduce the *rules*, not the code shape.
- Words written for a person (notifications) are keys of `messages.properties`, passed as `LocalizedText` so each recipient reads their language (`../docs/localization.md`).

## Commands

```powershell
.\mvnw.cmd test
.\mvnw.cmd spring-boot:run -Dspring-boot.run.profiles=local-postgres
```
