# JOVX-Admin: handoff for the "Spring only, one consistent UI" work

Written 2026-12-14 so the work can continue on another device or in a cloud session.
Read `CLAUDE.md`, `JOVX-Admin/CLAUDE.md`, `docs/migration-map.md` and `docs/cloud.md` first; this file adds what they do not say.

## 1. What the owner asked for

Goal: the Admin (staff) app with every function working, on the Spring Boot server only (no Supabase), with a consistent UI/UX.

Standing instructions from the owner (apply to every step):

1. **Always ask, never assume business logic.** Every business rule goes to the owner as a question before code. Technical design is the engineer's call.
2. **Master agent mode.** Claude acts as senior software engineer and code reviewer: it owns the plan, splits the work between subagents, gives each a fitting role and a closed brief, reviews every branch itself, and integrates. Subagents run on **Sonnet 5.5 with High effort**, each in its own worktree and branch from `origin/main`.
3. Answer the owner in Arabic. Code, commits and docs in English; user-facing app strings in Arabic.
4. Push, merge to `main` and `backend-migrate` only when the owner asks in chat. Flyway files are applied with `backend-migrate` before the code reaches `origin/main`.
5. Other sessions of the owner push to `origin/main` during the day: `git fetch` before branching and before merging, and audit `origin/main`, not a local checkout.

## 2. State of the Admin app (audit of `origin/main` at `10cb2c7`, still valid at `74cbed1`)

Staff sign-in is on Spring since 2026-12-04, so there is no Supabase session: every legacy screen opens and shows
"هذه الشاشة لم تُنقل إلى الخادم الجديد بعد" (`JOVX-Admin/lib/core/network/admin_api.dart`). No legacy call can succeed.

**Works on Spring (13):** sign-in/session/device unlock, app update, customer support, membership sale with a printed card
(not yet run against a live server), renewal requests, partners list + add + activate, partner tiers, store map points,
store categories, partner ratings and reasons, sponsored ads.

**Server ready, screen still legacy (does not work):**

| Section | Spring routes | Missing |
|---|---|---|
| Members and member file | `/admin/members`, `/{id}`, `/renewals`, `/card/suspension`, `/pin`, `/family-accounts` | the screen; paging/filters (change 4); card reactivation (change 5) |
| Card stock | `/admin/member-cards`, `/batches` | the screen (the server neither deletes a card nor generates codes) |
| Partner details and edit | `/admin/partners/{id}` + status, discount, pin, stores, hours, employees, termination | the screen (a row tap shows a read-only summary) |
| Partner wallets | `/admin/wallets/*` | the screen |
| Account deletions | `/admin/account-deletions/*` | the screen |
| Notifications | `/admin/messages`, `/partner-messages`, `/notification-settings`, `/notification-stats` | the screen; staff push registration fails silently (`admin_push_service.dart` still calls the legacy function) |
| Partner product review | `/admin/catalog/products` + approve/reject/hide | the screen |
| In the server with no screen at all | membership plans, legal documents, app releases, roles/permissions, member-locations report | owner decision: is a screen needed? |

**No Spring module at all:** JOVX store (products, stock, orders), points settings, grocery "دكان الحارة", daily rewards,
draws, watch-and-earn videos, partner gifts, activation codes, family invite, membership applications, the "all operations"
and audit logs, frozen points and points returns.

**Structural findings**
- `RenewalContactScreen` (Spring) is unreachable: its only entry is in `MoreScreen`, which nothing opens (fixed by change 1).
- Capabilities are a hardcoded role table (`core/access/admin_capabilities.dart`), not read from `GET /session`.
- The home screen mixes legacy grocery/store queues (failing) with Spring support. The staff "focus" area never renders.
- Dead code: `features/more/`, `features/operations/`, `PartnerAdminDetailsScreen` and its children (~3000 lines), `MetricCard`.
- Everything that ties the app to Supabase: `lib/data/admin_repository.dart`, `lib/core/network/admin_api.dart`, `lib/core/config/admin_config.dart`.

**UI/UX findings:** a design system exists (`core/theme/admin_tokens.dart`, `admin_theme.dart`, `widgets/admin_widgets.dart`)
but is applied unevenly: 14 hand-typed font sizes, radii outside the tokens, literal colours, three ways to show a load
error, about 55 hand-built confirm dialogs, four pagination looks, about 2000 Arabic lines inline in legacy widgets, mixed
terms for the same thing, three state-management styles, 13 files over 600 lines (all legacy), no dark mode.

## 3. Owner decisions of 2026-12-14 (do not re-ask)

1. Keep and build on Spring: the JOVX store with its orders, and points settings. Hidden until the owner decides: grocery and the four reward programs (daily rewards, draws, watch-and-earn videos, partner gifts).
2. Screens waiting for migration stay visible with the "not moved yet" message.
3. First feature: members and cards.
4. UI: keep the current visual identity; one template for every screen.
5. Delete for good: activation codes, family invite, membership applications review.
6. Card: add "reactivate a suspended card" to the server. No replacement-card feature.
7. Member list: server paging and filters first, then the screen.
8. Member list filters: membership state (active/expired), account activation (activated/not), card status (fine/suspended), plan. Order: newest first.
9. Card reactivation follows suspension exactly: same permission (`member.manage` or SUPER_ADMIN), no reason, no member notification, an audit event with the staff account, allowed on an expired membership. Scan tokens and the offline device dropped at suspension do not come back.
10. Section names everywhere: «الأعضاء» · «الشركاء والمتجر» · «السجلات».
11. Glossary: «عضو» · «كود» · «شريك» for the business and «متجر» for each selling location (never فرع / محل / تاجر) · currency «ل.س».

## 4. The plan (one feature per change, each with tests and its `migration-map.md` row)

| # | Change | Kind | Status |
|---|---|---|---|
| 1 | Navigation cleanup: hide grocery and reward programs, delete dead code, entry for the renewal WhatsApp number, section names | app | in progress, branch pushed |
| 2 | Delete activation codes, family invite, membership applications | app | not started |
| 3 | UI template foundation: `AdminText`, shared widgets, UI rules + glossary in `JOVX-Admin/CLAUDE.md`, one reference screen | app | in progress, branch pushed |
| 4 | `GET /admin/members`: paging and filters, contract, regenerated client | backend | in progress, branch pushed |
| 5 | Reactivate a suspended card | backend | not started |
| 6 | Members list and member file on Spring (read) | app | not started |
| 7 | Member file actions: renew, suspend, reactivate, reset PIN, remove family account | app | not started |
| 8 | Card stock on Spring | app | not started; ask the owner first: is deleting an unsold card needed? |
| 9–15 | Partner details and edit → partner wallets → account deletions → notifications + staff push on `/devices/token` → partner product review → home screen on Spring only → visibility from `GET /session` permissions | app | order confirmed with the owner at each step |
| 16 | New Spring modules: JOVX store and orders; points settings | backend + app | business rules from the owner before any code |
| 17 | Remove `admin_api.dart`, `admin_config.dart`, `AdminRepository`; needs the owner's final word on the hidden sections (build or delete) | app | last |

Waves (at most three agents at once, never two on the same files):
wave 1 = changes 1 ‖ 4 ‖ 3 · wave 2 = 2 ‖ 5 · wave 3 = 6 ‖ 8 · wave 4 = 7 ‖ applying the template to the screens already on Spring
(`partner_tiers`, `sponsored_ads`, `store_categories`, `partner_ratings`, `membership_sale`, `renewal_*`, `support`).
After each wave: independent `code-reviewer` pass + the lead's own review → fixes → merge into one integration branch →
full analyze and tests → report to the owner. The next wave starts from the integration branch.

Agent roles: backend engineer (`spring-feature-builder`), cleanup engineer and design-system engineer (`general-purpose`),
migration engineer (`supabase-to-api-migrator`), UI engineer (`flutter-refactorer`), independent reviewer (`code-reviewer`, read-only).

## 5. Where wave 1 stands (2026-12-14, about 14:00)

All three branches start from `origin/main` `74cbed1` and are pushed. **None is reviewed, none is confirmed green, none is merged.**
The agents were interrupted several times by a network error (HTTP 403 "network not allowed" on the Sonnet requests) and
were still running when this file was written; treat the branches as work in progress.

| Branch | Last commit | What is in it | What remains |
|---|---|---|---|
| `chore/admin-nav-cleanup` | `34458a1` (wip) | capabilities switch that hides grocery and reward programs, hub/records/dashboard/partners entries removed, `features/more` and `features/operations` deleted (`oversight_v2_model.dart` moved to `features/records/`), `MetricCard` removed, renewal-contact menu entry, section names, test updates, migration-map note | finish and confirm `flutter analyze` + `flutter test`; squash the two wip commits into proper commits; report; review |
| `feat/admin-ui-foundation` | `ee4587c` | `AdminText` and new tokens, `lib/widgets/admin_page_scaffold.dart`, `admin_loading_view.dart`, `admin_error_view.dart`, `admin_pager.dart`, `admin_common_strings.dart`, widget tests, `store_locations` as the reference screen, UI rules in `JOVX-Admin/CLAUDE.md` | confirm analyze + tests; report; review |
| `feat/admin-members-paging` | `c14633c` | controller, service, repository, a new method on `security::api` `AccountDirectory`, HTTP + service tests, PostgreSQL journey cases, OpenAPI contract, migration-map note | **Dart client not regenerated**: the generator touched 333 files (looks like line-ending noise) and nothing of it was committed, so regenerate cleanly and commit only real changes; confirm `mvnw test`; `flutter analyze` in `jovx_api_client`, `JOVX-Admin`, `JOVX-Member`; report; review |

Review checklist for the lead (not done yet): read each diff in full; run `flutter analyze` and `flutter test` in `JOVX-Admin`
and `.\mvnw.cmd test` in `JOVX-backend` yourself; for change 4 check that paging and filters are done in SQL over the whole
set, that the order has a deterministic tiebreak, and that `ModularArchitectureTest` is green; for change 1 check that
nothing that works was hidden (points, sponsored ads, notifications, store, members, cards, partners stay) and that a deep
link to a hidden destination lands on the dashboard; for change 3 check that the app's look did not change outside the
reference screen.

## 6. Open questions for the owner (ask when their turn comes)

- The "all operations" log, the audit log, frozen points and points-return requests: keep or hide?
- Are screens needed for membership plans, legal documents, app releases, roles/permissions, the member-locations report?
- What does the home screen show once grocery is hidden?
- Are there staff with roles other than ADMIN and SUPER_ADMIN (support, finance...)?
- Card stock: is deleting an unsold card needed? (before wave 3)
- Hidden sections (grocery, reward programs): build on Spring or delete? The app is not "Spring only" until this is answered.

## 7. Continuing on another device

1. `git fetch origin`, then check out the three wave-1 branches above (or let each agent do it in its own worktree).
2. Start Claude Code from the repository root and give it this file: "Read `docs/admin-app-handoff.md` and continue from section 5 as the master agent."
3. Finish and review wave 1, merge the accepted branches into an integration branch (suggested name `integrate/admin-spring`), report to the owner, then start wave 2.
4. Cloud sessions: see `docs/cloud.md` for what they cannot do.
