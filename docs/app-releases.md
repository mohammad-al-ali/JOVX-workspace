# App releases and in-app updates

Flow for each app (`member`, `admin`):

```
push to main touching the app
  -> workflow app-release: analyze, build signed release APK (API URL baked in)
  -> APK uploaded to a GitHub Release  {app}-{build}   in the public releases repository
  -> {app}/android/version.json written to that repository's gh-pages branch
  -> (AUTO_PUBLISH=true) backend imports the manifest and publishes it as an OPTIONAL update
  -> the app asks GET /api/v1/app-updates and offers the update
```

The source repository stays private; only APKs and the manifest are public.

## One-time setup

### 1. Releases repository

Create the public repository `mohammad-al-ali/jovx-releases` (empty, with a README so it has a default branch).
After the first workflow run creates the `gh-pages` branch: Settings → Pages → Deploy from a branch → `gh-pages` / root.

Manifest URL the backend reads: `https://mohammad-al-ali.github.io/jovx-releases/{app}/android/version.json`.

### 2. Signing keys

One key per app. Run locally and choose your own passwords; **back up both `.jks` files and their passwords**.
Android only installs an update signed with the same key, so a lost key means every user reinstalls.

```powershell
keytool -genkeypair -v -keystore jovx-member-release.jks -alias jovx-member -keyalg RSA -keysize 4096 -validity 10000
keytool -genkeypair -v -keystore jovx-admin-release.jks -alias jovx-admin -keyalg RSA -keysize 4096 -validity 10000
```

Base64 for the GitHub secret (copies it to the clipboard):

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("jovx-member-release.jks")) | Set-Clipboard
```

### 3. GitHub secrets and variables (repository `JOVX-workspace`)

| Secret | Value |
|---|---|
| `MEMBER_KEYSTORE_BASE64`, `MEMBER_KEYSTORE_PASSWORD`, `MEMBER_KEY_ALIAS`, `MEMBER_KEY_PASSWORD` | member signing key |
| `ADMIN_KEYSTORE_BASE64`, `ADMIN_KEYSTORE_PASSWORD`, `ADMIN_KEY_ALIAS`, `ADMIN_KEY_PASSWORD` | admin signing key |
| `RELEASES_REPO_TOKEN` | fine-grained personal access token limited to `jovx-releases`, permission Contents: read and write |
| `RELEASE_CI_TOKEN` | the same random value set as `RELEASE_CI_TOKEN` on Render (at least 32 characters) |

| Variable | Value |
|---|---|
| `AUTO_PUBLISH` | `true` to publish every build automatically; anything else stops after the upload |
| `JOVX_API_BASE_URL` | optional; default `https://jovx-backend-sy.onrender.com` |
| `RELEASES_REPO` | optional; default `mohammad-al-ali/jovx-releases` |

### 4. Render environment

`RELEASES_MANIFEST_BASE_URL=https://mohammad-al-ali.github.io/jovx-releases`,
`RELEASES_DOWNLOAD_URL_PREFIX=https://github.com/mohammad-al-ali/jovx-releases/releases/download/`,
`RELEASE_CI_TOKEN=<random value>` and `RELEASE_CI_ACTOR_ID=<id of an existing administrator account>`
(the account pipeline releases are recorded under; `users.id` of your SUPER_ADMIN is fine).
The token only allows `POST /api/v1/ci/app-releases/{app}/publish`: publish the build the manifest names, as OPTIONAL.

## Build numbers

`build number = offset + workflow run number` (member offset 2000, admin 1000), so every CI build is higher than
any earlier one. The version name comes from `pubspec.yaml`: raise the short number there
(`1.0.0`, before the `+`) with each release. The apps show only that short number, never the build number. The backend keeps one release per build number.

## First install

Builds distributed before this pipeline were signed with a debug key. Uninstall them once and install the first
release APK from `https://github.com/mohammad-al-ali/jovx-releases/releases`; later updates install in place.

## Publishing by hand (when AUTO_PUBLISH is off)

An administrator with `app.release.manage` (or a SUPER_ADMIN) calls, with a bearer token:

```text
POST /api/v1/admin/app-releases/{app}/import                     -> the release as DRAFT (returns its id)
PUT  /api/v1/admin/app-releases/releases/{id}/policy             {"mode":"OPTIONAL"} or {"mode":"REQUIRED"}
POST /api/v1/admin/app-releases/releases/{id}/publish
POST /api/v1/admin/app-releases/releases/{id}/withdraw           stop offering a bad build
PUT  /api/v1/admin/app-releases/{app}/min-supported              {"minSupportedBuild": N}  force older builds to update
```

## Permanent download links (QR codes)

Each build is also uploaded to a release whose address never changes:

| App | Address | QR code |
|---|---|---|
| Member | `https://github.com/mohammad-al-ali/jovx-releases/releases/download/member-latest/jovx-member.apk` | [qr/member.png](qr/member.png) |
| Admin | `https://github.com/mohammad-al-ali/jovx-releases/releases/download/admin-latest/jovx-admin.apk` | [qr/admin.png](qr/admin.png) |

The address works after the first successful build of that app. It serves the newest **built** APK, whether or not
that build is published on the backend, and withdrawing a release there does not change it. To roll back, upload the
previous APK to the same release (`gh release upload {app}-latest jovx-{app}.apk --clobber`).
While a new file is being uploaded the address can fail for a few seconds.

## Notes

- Everything merged to `main` that touches an app reaches users when `AUTO_PUBLISH` is `true`.
- App tests run in the workflow but do not block a release.
- Re-run a failed release from the Actions tab (`workflow_dispatch`, choose the app); it gets a new build number.
