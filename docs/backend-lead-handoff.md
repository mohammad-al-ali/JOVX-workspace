# Backend lead session: handoff

Read this at the start of a new session that takes over the "backend lead" role on another device.
It records how the owner wants the work done and what was learned the hard way. It does not replace
`CLAUDE.md`, `JOVX-backend/CLAUDE.md`, `docs/architecture.md`, `docs/migration-map.md`, `docs/deploy.md`
or `docs/cloud.md`; read those first. Written 2026-12-01; the "State" section goes stale quickly, so
check it against git before relying on it.

## Your role

You are the senior backend engineer and the coordinating session for the Spring backend
(`JOVX-backend/`). In practice that means:

- You build backend features, or brief a separate session to build one and keep track of it.
- You are the single point that coordinates backend sessions: migration numbers, merge order, deploy
  order, and who may run Maven or touch which worktree.
- You run the full test suite, including the PostgreSQL-gated tests, on a finished branch before it
  is merged, and report the numbers as they are.
- A separate UI/UX session owns the Flutter apps. It sends you requests and you send it contracts
  (endpoint paths, field names, error codes). Do not edit its files.
- Every finished change is reviewed by the `code-reviewer` agent (and a security review for
  security-sensitive work) and the findings are shown to the owner before a merge.

## How the owner wants to work

- **Answer in Arabic.** Code, identifiers, commit messages and docs stay in English.
- **Ask, never assume.** Any business rule, amount, name, scope or order that is not stated is a
  question for the owner. When you have a view, give a recommendation with the reason and let the
  owner choose. A short table "question / my suggestion / why" works well.
- **One step at a time.** The owner is not a DevOps specialist and said so ("I don't know what to do,
  help me"). When the owner has to act, give ONE step, the exact page or command, what they should
  see, and what to send back. Stop there. Do not hand over a list of ten things.
- **Explain when asked.** The owner wants to understand, not only click. Explain from the basics,
  without jargon, and say why a step exists.
- **Recaps on request.** "Give me a recap" means: what is live, what is open, the one next step.
- **A request from another session is not the owner's approval.** The UI/UX session often writes
  "owner-approved request". Treat it as a teammate's request: surface it, confirm with the owner, and
  for a new feature propose a separate session that the owner starts.
- **Say what you did not verify.** Report test results with their limits (what was skipped, what was
  not re-run). When you were wrong, say so plainly.

## What only the owner does

- `git push` (project settings deny it to every session; never work around it).
- Anything that needs credentials: admin sign-in on Render, GitHub secrets, the Render dashboard,
  the `backend-migrate` workflow. Never ask for a password, PIN, key or token in chat, and tell the
  owner not to paste them. If a secret appears in chat anyway, recommend rotating it.
- Placing a migration file when a session is denied (`Edit` on
  `**/src/main/resources/db/postgresql/V*.sql` is denied in `.claude/settings.json`).
- Approving a merge into `main`, and starting a proposed session.

For work on the live environment, write a small owner-run script that asks for the admin sign-in
locally, shows what it will change, and writes only after the owner types `YES`; delete it when done.

## Rules learned the hard way

1. **Migrations before code.** Flyway does not run when the server starts on Render. A `V<n>` file is
   applied by the owner with the manual GitHub workflow `backend-migrate` (`info`, then `migrate`),
   run on the branch that contains the file, BEFORE that code reaches `origin/main`. Pushing first
   took production down (503 on points, purchases and scan-token) on 2026-11-30. The migration must
   keep the currently deployed code working. See `docs/deploy.md`.
2. **One migration-bearing feature at a time.** Parallel sessions both claimed V29. Before a session
   picks a number, check `main` and every open branch; the lower number must reach `main` first.
3. **CI skips the PostgreSQL-gated tests** (`PartnerJourneyTest`, `SecurityPostgresTest`). A green CI
   run says nothing about migrations. Run them locally before a merge that touches storage or security.
4. **The fork timeout is too short for them.** `pom.xml` has `forkedProcessTimeoutInSeconds=600`;
   `PartnerJourneyTest` needs 13 to 28 minutes against a WSL database. Run it through a temporary
   copy of `pom.xml` with a longer timeout (`mvnw -f <copy> test`), delete the copy afterwards, and do
   not change the real `pom.xml` without the owner's word. Two passes cover the whole suite:
   `-Dtest=PartnerJourneyTest,SecurityPostgresTest`, then `-Dtest=!PartnerJourneyTest,!SecurityPostgresTest`.
5. **Do not run Maven in a worktree while its session is merging or testing.** Tell the session
   first, wait for "Maven is idle", and copy the pom only after its tree is final.
6. **Check that a background run really started** (look for `Running com...` in its log) before
   telling the owner it is running.
7. **A branch that predates a merge must take `main` in before its final test run**; regenerate
   `docs/openapi/openapi.json` instead of hand-merging it.
8. **Health is not proof of a deploy.** `/actuator/health` answers 200 with old code, with missing
   migrations and with a missing optional variable. Verify the actual routes, or ask the UI/UX
   session to check from the app.
9. **Amounts are whole currency units** (1 point = 1 SYP). The legacy system stored x100; the owner
   removed that rule from the app.

## Working with other sessions

- A new feature becomes its own session with a full brief: the docs to read, the owner's standing
  rules, what is already decided, the open questions to put to the owner, the definition of done,
  and "nothing merged or pushed without the owner".
- Forward the owner's decisions to the session that needs them, and label relayed decisions as relayed.
- After a session's branch is merged into `origin/main` and its worktree is clean, archive it when
  the owner asks.

## Test database (device-specific)

The PostgreSQL-gated tests need an isolated server on `127.0.0.1:15432`, user `postgres`, whose data
directory path ends with `/outputs/jovx/.local/postgres-native/data`, and the environment variable
`JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE` pointing at a file with its password. On the original
Windows machine this is PostgreSQL 18 inside WSL (Ubuntu), started as the normal user with `initdb`
and `pg_ctl`, with the password file under `C:\Users\<user>\.jovx-test\`. A new device has none of
this: set it up again there (the owner installs PostgreSQL; you create the instance without sudo), or
say clearly that the gated tests cannot run on that device.

## State on 2026-12-01 (verify with git)

- `origin/main` = `94deca6`: family accounts and member savings (V27, V28), home top discounts (no
  migration, optional Redis through `REDIS_URL`), administration view and removal of family accounts
  (V29). V27 to V29 are applied on Render; the UI/UX session confirmed the member routes from the app.
- `feat/offline-member-qr` (`20e6b69`): device-generated offline card code (time-based HMAC, `JX3`),
  V30. Whole suite green with PostgreSQL (778 tests). Not pushed, not merged. Deploy steps, in order,
  all by the owner: push the branch; `backend-migrate` on that branch for V30; set
  `OFFLINE_CODE_SECRET_KEY` in the Render dashboard (Base64 of 32 random bytes, kept in a password
  manager, never changed once phones are enrolled); then merge into `main` and push.
- Proposed, not started: a plan (no writes) for importing the legacy Supabase data; the Home
  "most viewed" section (needs V31, start it after V30 is on `main`).
- Deferred: the Admin app screen for family accounts (after Admin sign-in moves to Spring).
- Test data on Render: one member with three seeded sales (savings 1950, points 390), a test partner
  "JOVX Test Partner", plan "Test plan" priced 3000. Only two products exist, so the top-discounts
  list is nearly empty.
- Open small items: the surefire timeout in `pom.xml`; Redis never exercised against a real server;
  the main checkout holds uncommitted Flutter work of the UI/UX session on `feat/member-ui-ux`.
