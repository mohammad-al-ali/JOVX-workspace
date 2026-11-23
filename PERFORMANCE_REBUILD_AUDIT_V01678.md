# JOVX Member v0.16.78 — Rebuild Audit

Status: RC
Base: v0.16.77 Local Typography / No Runtime Fetch
Version: 0.16.78+1678
Date: 2026-08-25

## Goal
Reduce UI work caused by broad `ChangeNotifier` notifications without changing product behavior, API contracts, persistence, or visual design.

## Changes

### 1. Root navigation gate isolation
`MaterialApp.home` no longer listens to every `JovxController.notifyListeners()` call.
A dedicated `appGateNotifier` now updates the root only for states that can actually change the root destination:
- boot completion
- onboarding completion
- member session acceptance/login
- guest enter/leave
- logout

Catalog, member refresh, location, favorites, and other feature updates no longer rebuild the whole `MaterialApp -> AppShell` tree.

### 2. Active-tab controller scoping
`_ActiveControllerPage` now:
- listens to the app controller only while its tab is active;
- compares a page-specific revision before rebuilding;
- does not rebuild the tab that is leaving the foreground;
- catches relevant state changes accumulated while a tab was parked in `IndexedStack` and rebuilds once when needed.

Page revisions:
- Home: member, daily reward gate, catalog/loading/error, discovery coordinates.
- Partners: catalog/loading/error, member experience/favorites, discovery coordinates.
- Card/Profile: member/session state.
- Store: no app-shell rebuild; Store owns a scoped app-state bridge.

### 3. Duplicate listener removal for AppShell Partners/Profile
`PartnersScreen` and `ProfileScreen` support `listenToController: false` when hosted by AppShell.
This removes the previous duplicate path where both AppShell and the screen's own `AnimatedBuilder` could rebuild from the same controller notification.
Standalone PartnersScreen keeps its own listener by default, preserving Home routes that open it directly.

### 4. Store app-state bridge
`JovxStoreController` now listens to `JovxController` directly but forwards only changes relevant to Store:
- membership state
- member points

This keeps direct Store routes correct while avoiding broad AppShell rebuilds. The listener is removed in `dispose()`.

### 5. Store derived-list memoization
The Store screen now memoizes:
- categories
- featured products
- filtered/sorted product results

Cart, address, notification, delivery-quote, and other Store notifications no longer repeat the full product filter/sort pipeline when products/filter/search/favorites did not change.

## Safety / Scope
No endpoint, authentication, session-storage, image-cache, delivery, checkout, partner logic, or UI design was changed in this pass.

Changed source files only:
- `lib/main.dart`
- `lib/core/app/jovx_controller.dart`
- `lib/core/router/app_shell.dart`
- `lib/features/partners/presentation/partners_screen.dart`
- `lib/features/profile/presentation/profile_screen.dart`
- `lib/features/store/presentation/store_controller.dart`
- `lib/features/store/presentation/store_screen.dart`
- `pubspec.yaml`

## Static verification
- Delimiter/brace lexical balance checked on every changed Dart source file.
- `pubspec.yaml` parsed successfully.
- Version verified as `0.16.78+1678`.
- Directory diff verified that only intended source/version files plus this audit note changed.
- Flutter SDK is not available in the execution environment; Android/Flutter compile and device profiling remain required before Official promotion.

## Device test focus
1. Cold launch and Home interaction.
2. Switch Home -> Partners -> Store -> Home repeatedly.
3. While on Home, allow member/catalog background refresh and observe scrolling.
4. Partners: favorite/unfavorite, search, category and nearby sorting.
5. Store: add/remove cart items and confirm the product grid does not visibly hitch/re-sort unnecessarily.
6. Profile/Card after a member refresh.
