# ADR 0003 — OpenAPI is the contract; Dart client is generated

Status: accepted

**Decision.** Spring exposes OpenAPI via springdoc. A shared Dart package `jovx_api_client` is generated from it and consumed by both apps.
No hand-written endpoint strings or JSON parsing in feature code.

**Consequences.** Backend DTO changes surface as compile errors in Flutter. Regenerate the client in the same change that alters an endpoint.

## Implementation (2026-11-23)

- Contract: `JOVX-backend/docs/openapi/openapi.json`, produced by `OpenApiContractTest` (no database needed; fails when stale).
- Client: sibling package `jovx_api_client/` (swagger_parser → retrofit + freezed + json_serializable). Generated code is committed so apps do not run build_runner for it.
- Hand-written runtime in the same package: `createJovxDio` (bearer, single-flight refresh, retry-once, `ApiFailure`), `TokenStore`.
- Apps depend on it with `path: ../jovx_api_client`. This works because backend, apps and client live in one monorepo (decided 2026-11-24, for cloud sessions that see a single repository).
