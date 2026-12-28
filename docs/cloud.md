# Working from other devices and cloud sessions

The whole platform is one Git repository. A Claude Code **cloud session** clones it, so it sees the backend,
both apps, the generated client, the docs and `.claude/` together. Local sessions use the same layout.

## Start or continue

- Local: open the repository root in Claude Code.
- Cloud / other device: start a cloud session on this repository from claude.ai/code or the Claude app, on the branch you want.
  Commit and push first; a cloud session only sees what is on GitHub.
- Continue a local session in the cloud: use "Continue in cloud" (the branch is pushed for you).

## What a cloud session can and cannot do

| Task | Cloud |
|---|---|
| Edit code, docs, migrations; read the migration map | yes |
| Backend: `.\mvnw.cmd test` (Java 21 + Maven wrapper) | yes if the environment has JDK 21; database-gated tests stay skipped (no PostgreSQL) |
| Regenerate the OpenAPI contract and Dart client | yes (`OpenApiContractTest -Dopenapi.write=true`, then `dart run swagger_parser`) |
| Flutter `analyze` / `test` | only if the cloud environment has the Flutter SDK; otherwise do it locally |
| Run the apps on a device/emulator | no |
| Anything needing real credentials (DB, JWT keys, Firebase service account, S3) | no: never commit them; use local env vars |

## Rules that still apply

Branch per change, never commit to `main`, one feature per change, update `docs/migration-map.md` in the same change
(see `CLAUDE.md`). Every test is expected to pass; test behaviour, not the text of source files.
