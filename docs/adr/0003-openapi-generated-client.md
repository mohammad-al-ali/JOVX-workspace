# ADR 0003 — OpenAPI is the contract; Dart client is generated

Status: accepted

**Decision.** Spring exposes OpenAPI via springdoc. A shared Dart package `jovx_api_client` is generated from it and consumed by both apps.
No hand-written endpoint strings or JSON parsing in feature code.

**Consequences.** Backend DTO changes surface as compile errors in Flutter. Regenerate the client in the same change that alters an endpoint.
