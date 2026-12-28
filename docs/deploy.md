# Deployment

## Backend on Render

Service: `jovx-backend-sy` → https://jovx-backend-sy.onrender.com (Docker, built from `JOVX-backend/Dockerfile`).

Flow: push to `main` touching `JOVX-backend/**` → GitHub workflow `backend` (`mvn verify`) → Render deploys when the check passes.

### Render dashboard settings (one time)

| Setting | Value |
|---|---|
| Repository / branch | `mohammad-al-ali/JOVX-workspace` / `main` |
| Root Directory | `JOVX-backend` |
| Auto-Deploy | After CI Checks Pass |
| Build Filter (included paths) | `JOVX-backend/**` |
| Health Check Path | `/actuator/health` |
| Secret Files | `public.pem`, `private.pem` (a key pair used only by Render) |

Environment variables: `DB_URL`, `DB_USERNAME`, `DB_PASSWORD`, `JWT_PUBLIC_KEY_LOCATION=file:/etc/secrets/public.pem`,
`JWT_PRIVATE_KEY_LOCATION=file:/etc/secrets/private.pem`, and for in-app updates
`RELEASES_MANIFEST_BASE_URL=https://mohammad-al-ali.github.io/jovx-releases` and
`RELEASES_DOWNLOAD_URL_PREFIX=https://github.com/mohammad-al-ali/jovx-releases/releases/download/`.
For card codes shown without a connection (V30): `OFFLINE_CODE_SECRET_KEY`, a secret of 32 random bytes in base64,
typed only into the Render dashboard before the deploy. Set it once and keep it: after a change every phone has to
enrol again. Empty means the feature is off.
`render.yaml` at the repository root records the same configuration.

### Client address behind the proxy

The per-address attempt limits read the client from `CF-Connecting-IP`, which Cloudflare (in front of every Render
service) overwrites. The `Dockerfile` sets `CLIENT_IP_HEADER` for this; no dashboard step. On a host without Cloudflare
set it empty. After a deploy, sign in once and check the log has no `No usable CF-Connecting-IP header`.

### Database errors in the log

Every 503 caused by the database logs `Answered 503 to <method> <route> (SQLState ...)` with its cause. Row values are
kept out (`logServerErrorDetail=false`).

### Shared cache (Redis, optional)

Set `REDIS_URL` (`redis://...` or `rediss://...` for TLS; it holds the password, so dashboard only) to keep the
Home "Biggest discounts" candidates in Redis. Without it, or while Redis does not answer, the server computes
them from the database on every request; an invalid URL switches the cache off and is logged at start.
`TOP_DISCOUNTS_CACHE` (default `1h`) is the entry's expiry; `TOP_DISCOUNTS_MINIMUM_PERCENT` (default `5`) the
lowest discount that enters the list.
Not yet proven: the Redis commands have only run against a stand-in, never a real Redis server, so check the
Home list after the first deploy with `REDIS_URL` (change a product, see it change). With more than one instance,
or across a restart, a change whose invalidation could not reach Redis shows only after the entry expires.

### Database migrations

Flyway does **not** run when the server starts. The server only checks: when the database lacks a `V<n>__*.sql`
of the build it refuses to start and names the missing ones, so Render keeps the previous version running. It reads
`flyway_schema_history`; if `DB_USERNAME` may not read that table, the log says `Schema version NOT checked` and the
server starts unchecked: run `GRANT SELECT ON flyway_schema_history TO <DB_USERNAME>` as the migration user.
`SCHEMA_CHECK_ENABLED=false` skips the check (emergencies, or a local branch ahead of a shared database).

1. Write the migration so the currently deployed code keeps working (add first, remove later).
2. Before merging the pull request, run the `backend-migrate` workflow (Actions → backend-migrate → Run workflow):
   first with `info` to see what is pending, then with `migrate`.
3. Merge. Render deploys the new code against the migrated schema.

The workflow applies the migrations of the branch it runs on, so that branch must also contain every migration already
applied to the database: merge `main` into it first.

The workflow uses the repository secrets `JOVX_MIGRATION_URL` (JDBC URL), `JOVX_MIGRATION_USER` and `JOVX_MIGRATION_PASSWORD`,
and the GitHub environment `production` (add required reviewers there to gate it).

### Database tests in CI

The `backend` workflow starts a throwaway PostgreSQL 18 container, so the database-gated tests run there too, and it
fails when any test is skipped. With Render's Auto-Deploy on "After CI Checks Pass", a `main` whose SQL fails on a
real database is therefore not deployed. Locally they still need the isolated server and
`JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE` (docs/backend-lead-handoff.md).

### Checking a deploy

```text
GET https://jovx-backend-sy.onrender.com/actuator/health            -> {"status":"UP"}
GET https://jovx-backend-sy.onrender.com/api/v1/public/membership-plans -> 200 (reads the database)
```

A free Render instance sleeps when idle; the first request after that can take about a minute.

## Running the backend locally against a hosted database

See "التشغيل المحلي بملف .env" in `JOVX-backend/README.md` (`run-local.ps1`).
