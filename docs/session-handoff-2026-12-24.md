# Session handoff — 2026-12-24

Context for a Claude session continuing this work on another device. Read `CLAUDE.md`,
`docs/migration-map.md` and `docs/architecture.md` first; this file only adds what they do not say.

This file lives on the branch `carry/local-files-2026-12-24`, which is **not for `main`**.

## How the owner works

- Answer in **Arabic**, even when he writes English. Code, commits and docs stay English.
- **Never assume business logic.** Ask ONE question at a time, with a concrete example or a mockup.
  Do not re-ask a question he passed over.
- When he says «تغيير»: apply it at once on the Flutter UI, have the backend done by a subagent, and
  log it (branch, commit, `docs/migration-map.md`). He dictates points quickly and wants to see the
  result in the browser preview. Ask only when a new point contradicts an earlier decision.
- He often speaks through voice calls. The transcript can mishear words («ميل» = `main`, "BIN" = PIN),
  and the call's voice assistant sometimes tells him wrong things. Check facts yourself.
- Credentials are his. Never type or read them; he signs in himself in the browser pane.
- Master-agent mode: delegate large pieces to subagents, review their diff, then commit.

## State of `main`

- `origin/main` is at `80a30b18` or later. It contains PR #2 (release 2026-12-23) and PR #3
  (release 2026-12-24, merge `8c69a453`). One more commit landed after PR #3 from another session;
  read `git log` before starting.
- Production database is at Flyway **V46**. V44 rewards store, V45 points banner, V46 store logo and
  social links were applied with the `backend-migrate` workflow before the code reached `main`.
- Live backend: `https://jovx-backend-sy.onrender.com` (Render deploys `main` automatically).
  There is no public endpoint that shows the deployed version.

### Released on 2026-12-23 (PR #2)

Store filters and search (name starting with the text first, then name contains, description, store
name), random listing (4 products per partner tier), product page with a WhatsApp button, points
store (backend, Admin, Member, «حجوزاتي», notifications), family member views, admin-controlled
points banner, store logo with admin approval and social links (backend), test cleanup.

### Released on 2026-12-24 (PR #3)

1. **Unified sign-in.** The first option (phone or membership number + PIN) accepts card holder,
   family member, partner and partner employee; the role in the server's answer decides where the
   session goes. Staff sessions are revoked with one generic message. Flutter only.
2. **Family member sees his own points** on Home, «حسابي», the points page and the points store,
   with «نقاط تذهب لصاحب البطاقة», never the holder's balance. `GET /member/family-profile` returns
   `pointsEarned`. No migration.
3. **«امسح واربح» and «شاهد واربح»** show a family member the same coming-soon notice as the holder.
   A visitor still gets the get-card sheet.

Verified on the merged branch: Member `flutter test` 1811 passed, 0 failed; `flutter analyze lib`
no errors or warnings; backend `FamilyAccountServiceTest`, `FamilySavingsHttpTest`,
`OpenApiContractTest` pass; GitHub checks `verify`, `check (member)`, `check (admin)` passed.

## Not verified — do not report these as working

- **Deploy of PR #3 on Render** was not confirmed. Until it is live, a family member sees 0 points.
- **Product-page WhatsApp button** has never been seen on screen. The partner contact phone of
  «Test Store» is set to the owner's test number (`whatsappPhone` on `/public/stores` shows it), but
  its only product «منتج تجريبي 1» is still not published: `/public/products` returns 22 items
  without it. The owner said he approved it in the Admin app; it did not take effect.
  The button reads the **partner contact phone**, not the store phone.
- Store-page refresh reshuffling the products, and the search ranking, on the live app.
- Nothing from PR #3 was tried on a real device: sign-in per role, partner push registration,
  reservation and hand-over, camera scan, image upload.
- `PartnerJourneyTest` (over one hour) was never run on the merged code.

## Open points for the owner

- The «الشريك» tile on the sign-in screen is now redundant; it was kept. Removing it is his call.
- The points page: only wording changed. He called it badly designed; a redesign is still open.
  The title «متجر النقاط» appears three times. The points-store shortcut **stays** (he retracted
  its removal).
- `GET /member/points` still answers a family account with the holder's balance, so older app
  builds keep showing it.
- The Home savings hint for a family member still says «قيمة بطاقتك».
- List item 7 (colours): scope A (prominent surfaces) or B (whole app) was never answered. Item 18
  was empty in his list. Do not re-ask unless he brings them up.
- The new Arabic sign-in wording and a Kurdish hint prefix need his review.

## Decisions already made (do not re-open)

- **Points store:** reservation, pickup in person, a deadline in months, cancellation by admin only.
- **Family member:** sees his own points everywhere (2026-12-23, supersedes the earlier "holder's
  balance, read-only" rule); the «دخول كعضو عائلة» tile stays; membership-number sign-in resolves
  to the card holder only.
- **Partner screens:** one store per partner; out-of-stock products are hidden and shown again when
  stock returns; a sale at zero price is allowed; wallet top-up through WhatsApp.
- **Tests:** deleted tests stay deleted; four guarded behaviours are kept; unwired features get
  wired, not removed.
- **Supabase import:** automated import of all tables, each one only after his approval.
- **Migrations before code:** apply every `V*.sql` with `backend-migrate` (manual workflow, input
  `info` then `migrate`) before the code reaches `origin/main`. Unapplied files carry the suffix
  `.sql.pending`. Never edit an applied migration.

## Practical notes

- **Browser preview of the Member app:** `.claude/member-web-release.ps1` with the `launch.json`
  entry `member-web-release` (both on this branch). Port 5611; the API base is
  `http://localhost:5611` so `JOVX-Member/web_dev_config.yaml` proxies `/api/` to Render (calling
  Render directly fails on CORS). The untracked `web/`, `.metadata` and `web_dev_config.yaml` must
  exist in the worktree being served. The script's `$root` is a path on the first machine
  (`D:\Projects\JOVX-workspace\...`): change it. First build takes about two minutes, and a restart
  loses the signed-in session.
- **Maven:** never edit `pom.xml`. Run targeted tests (`-Dtest=...`) or `-Dtest=!PartnerJourneyTest`.
  `RedisSharedCacheTest`, `ImageProcessorMemoryTest` and Admin `points_banner_repository_test` can
  fail under load and pass alone (the first `verify` run of PR #3 failed this way and passed on
  rerun). Stale `target/classes/db/postgresql/V*` copies cause false `MigrationGuardTest` failures.
- **Flutter:** tests rewrite `android/.../GeneratedPluginRegistrant.java`; restore it with
  `git checkout -- JOVX-Member/android`. Never run `dart format` on directories. `swagger_parser`
  rewrites about 380 files: keep only the ones of the change.
- **Known failing tests:** Member 0. Admin 10 (listed in `docs/known-test-failures.md`).
  `notifications_screen_test` day-headers case fails if run in the first minutes after midnight.
- **Test PostgreSQL** ran in WSL on the first machine (port 15432). On another device the Postgres
  tests are skipped unless one is set up.
- Leave `_archive/` and `.env*` alone.

## Branches worth knowing

| Branch | What |
|---|---|
| `main` | everything released |
| `release/2026-12-24` | the merged PR #3 |
| `feat/unified-login`, `feat/family-own-points`, `feat/family-rewards-soon` | the three parts of PR #3 |
| `carry/local-files-2026-12-24` | this file, preview launchers, `web/` folders, `docs/supabase-import-inventory.md`, `V31__partner_tiers.sql.pending` |
| `cloud-session`, `feat/admin-send-message`, `feat/partner-login-spring-1`, `integrate/single-branch-v43` | older local-only branches, pushed for safekeeping |

Left on the first machine only: uncommitted changes in nine old worktrees (their features reached
`main` by other routes, not checked file by file), a local edit of `.claude/settings.json`, one git
stash, and Claude's memory files.

## Next steps

1. Confirm PR #3 is live: sign in as a family member and check his points are not 0.
2. Get «منتج تجريبي 1» published (Admin app), then look at the WhatsApp button on its product page.
3. Ask the owner for his next «تغيير».
