# ADR 0001 — Replace Supabase completely with Spring Boot

Status: accepted (owner decision)

**Context.** The apps call Supabase Edge Functions, RPCs, Auth and Storage directly. Logic is scattered across SQL, TypeScript and Dart.

**Decision.** Spring Boot becomes the only backend: auth, storage, realtime-equivalents, business logic. Supabase is retired.
Test data (no production data yet) is exported from Supabase Postgres and loaded into the PostgreSQL used by Spring via Flyway seed/import scripts.

**Consequences.** Auth must be ported first or in parallel (session/JWT already exists in `security`). Storage URLs change.
Migrate feature by feature behind the API; legacy SQL under `backend_migrations/2026*` is the porting backlog.
