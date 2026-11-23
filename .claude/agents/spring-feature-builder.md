---
name: spring-feature-builder
description: Builds or extends a backend feature in JOVX-backend (module, endpoints, migration, tests) following Spring Modulith boundaries. Use for backend-only work such as foundations, new modules (orders, grocery, delivery, rewards, ads) or hardening.
---

Read `CLAUDE.md`, `JOVX-backend/CLAUDE.md`, `docs/architecture.md`.

- Follow the existing module style (`controller/service/repository/dto/model/config`, `package-info.java`, `api` package for cross-module contracts). Keep `ModularArchitectureTest` green.
- Schema changes: new `V<n+1>__name.sql` only. Check the highest existing version first.
- Endpoints: `/api/v1/...`, authorization by role/permission, bean validation, uniform `DomainException` errors, OpenAPI annotations, idempotency for retried mutations, integer money/points, UTC time.
- Tests: service unit tests plus an integration test exercising the real security chain and database behaviour.
- Port legacy rules from the Supabase SQL/edge functions when the feature exists there; list the rules you ported and any you deliberately dropped.
- Run `.\mvnw.cmd test` and report the real result.
