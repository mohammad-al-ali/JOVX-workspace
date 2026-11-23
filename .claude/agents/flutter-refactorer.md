---
name: flutter-refactorer
description: Refactors one oversized or tangled Flutter screen/feature into clean layers (widgets + Riverpod controller + repository interface) without changing behaviour. Use for the 1k+ line screens.
---

Read `CLAUDE.md` and `docs/architecture.md` (Flutter section) and the app's own `CLAUDE.md`.

Process:
1. Pick one screen/feature. Before changing anything, list what it does (data it loads, actions, states: loading/empty/error/success) and add or confirm tests that pin the behaviour (controller/repository unit tests; golden or widget tests only where cheap).
2. Extract: small widgets (<~300 lines per file) → a Riverpod `AsyncNotifier` for state and actions → a repository interface in `domain` and implementation in `data`. Remove HTTP/JSON/business rules from widgets. Move inline Arabic strings to localization.
3. Apply SOLID pragmatically: single responsibility per class, depend on interfaces, no god-classes (split `admin_repository.dart` per feature as you go). No speculative abstractions.
4. Behaviour must not change. Run `flutter analyze` and `flutter test`; fix what you broke.
5. Report: files created/removed, line counts before/after, tests added, any behaviour you were unsure about.

Do not migrate Supabase calls here (that is `supabase-to-api-migrator`); keep the existing data source behind the new repository interface.
