# JOVX Member v0.16.73 — Shared Network Client RC

## Scope
This pass implements the second performance step only: connection reuse. It is built directly on v0.16.72 and intentionally does not yet change Image Cache V2 file-index behavior, Store boot ordering, local fonts, or widget rebuild policy.

## Changes
- Added `JovxHttpClients`, a process-wide owner for persistent HTTP clients.
- Every default `JovxApi()` instance now shares the same API client instead of allocating its own `http.Client`.
- Existing repository constructors still accept an injected client/API, so tests and future dependency injection remain compatible.
- The persistent image cache now downloads through one shared media client instead of top-level `http.get` calls that create short-lived clients.
- Home market requests reuse the shared API/network client instead of creating a repository-local client.
- API traffic and media traffic use separate shared clients so image bursts do not require per-image client creation and remain isolated from API ownership.

## Why this matters
Before this pass, many feature repositories created separate `JovxApi()` objects, and each of those created a separate `http.Client`. Connection pools were therefore fragmented across features. Reusing process-wide clients allows keep-alive/TCP/TLS connections to be reused, reducing handshake latency and unnecessary socket churn during Home startup and navigation.

## Compatibility
- No endpoint, payload, authentication, retry, timeout, or session-refresh behavior was changed.
- No repository public API was removed.
- Injected mock/custom clients still take precedence over the shared defaults.

## Validation gates
1. Cold start and normal member login.
2. Navigate repeatedly Home → Partners → Store → Home and confirm no network-related regressions.
3. Open several partner/product images and confirm they still cache and render.
4. Pull-to-refresh Home/Partners/Store and confirm requests still complete.
5. Push notification navigation remains unchanged.
