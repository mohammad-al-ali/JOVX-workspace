# Target architecture

## Overview

```
Flutter Member app ─┐
                    ├─ HTTPS + JWT ─►  Spring Boot (JOVX-backend) ─► PostgreSQL (Flyway-managed)
Flutter Admin app  ─┘                     │
                                          ├─ object storage (S3-compatible / local in dev)
                                          └─ push (FCM) , scheduled jobs
```

The backend owns: auth/sessions, authorization, all business rules, persistence, file storage, notifications, scheduling.
The apps own: presentation, local UI state, caching, input validation for UX only (server re-validates).

## Backend (Spring Modulith)

Feature modules under `com.jovx.api`: `security`, `membership`, `partners`, `catalog`, `points`, `sales`, `wallets`, `notifications`, `releases`, `common`.

- Layers per module: `controller` (HTTP only) → `service` (use-cases, transactions) → `repository` (persistence) ; `dto` for the wire, `model` for domain.
- Modules talk through their `api` package only. `ModularArchitectureTest` must stay green.
- Controllers never contain logic and never expose entities. Errors go through `DomainException` → uniform error body.
- Every endpoint is versioned `/api/v1/...`, secured by role/permission, and documented in OpenAPI (springdoc).
- Money and points are integer minor units. Time is UTC.
- Idempotency keys on every mutating endpoint that can be retried by a flaky mobile network (orders, scans, payments, rewards).

## Flutter (both apps) — feature-first clean layers

```
lib/
  core/          cross-cutting only: api client, auth/session, theme, l10n, router, errors, widgets
  features/<feature>/
    presentation/   screens, widgets, controllers (Riverpod Notifiers) — no HTTP, no JSON
    domain/         entities, repository INTERFACES, use-case-level rules that are pure UI logic
    data/           repository implementations, DTOs/mappers, remote data source (generated API client)
```

Dependency rule: `presentation → domain ← data`. `domain` imports nothing from Flutter or `data`.

- State management: **Riverpod** (`flutter_riverpod` + `riverpod_annotation`). Controllers are `AsyncNotifier`s; screens `watch` them. No business logic in widgets.
- Navigation: `go_router`.
- Models: `freezed` + `json_serializable` (or the OpenAPI generator output). Immutable.
- Errors: repositories return typed failures; the UI maps them to Arabic messages in one place.
- Max ~300 lines per widget file. Split big screens into small widgets + a controller.

## Contract

Spring publishes OpenAPI (`/v3/api-docs`). The Dart client is **generated** from it into a shared package
(`jovx_api_client`, path dependency used by both apps). Do not hand-write HTTP calls or JSON parsing in features.

## Auth (replaces Supabase Auth)

Phone + PIN login → short-lived access JWT + rotating refresh token (`/api/v1/auth/login|refresh|logout`).
Roles: member, family member, partner, partner employee, courier, admin (with fine-grained permissions).
Apps keep tokens in `flutter_secure_storage` and refresh through one HTTP interceptor.

## Storage and realtime (replaces Supabase Storage / Realtime)

- Images/files: upload through Spring (`ImageStore`: local in dev, S3-compatible in prod), served via `/api/v1/public/images/...` or signed URLs.
- Pictures are chosen only through `jovx_image_upload` (`pickImageWithPreview`): nothing is uploaded before the person previews and confirms it. Each picture kind is an `ImageUploadSpec` in the app.
- Realtime: start with push (FCM) + pull-to-refresh/polling. Add SSE or WebSocket only for a screen that proves it needs it.
