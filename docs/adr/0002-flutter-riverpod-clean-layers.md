# ADR 0002 — Flutter: Riverpod + feature-first clean layers

Status: accepted (owner asked for best practices; recommendation adopted)

**Context.** Apps currently use plain `StatefulWidget` + a few `ChangeNotifier`s; UI, networking and rules are mixed (screens up to 2,700 lines).

**Decision.** Riverpod for state and dependency injection, `go_router` for navigation, `freezed` for models,
feature-first folders with `presentation / domain / data`. Repositories are interfaces in `domain`, implemented in `data`.

**Why Riverpod over Bloc.** Less boilerplate, compile-safe dependency injection, easy to test with overrides, good async support
(`AsyncNotifier`). Bloc is equally valid, but one choice across both apps matters more than which one.

**Consequences.** Refactor incrementally: introduce Riverpod at the app root, convert one feature at a time while migrating it to the API.
Do not mix patterns inside one feature.
