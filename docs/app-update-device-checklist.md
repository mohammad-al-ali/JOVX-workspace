# In-app update: checks on a real device before the first release

The updater (`lib/features/app_update` in both apps) is covered by unit and widget tests and builds cleanly,
but none of the following has been observed on a device. Run this list once with release-signed builds
before relying on in-app updates, and again after changing the signing key, the releases repository or the
hand-off to the installer (`AppUpdateInstaller` in each app's Android project).

Setup: install release build N on the device, publish release N+1 through the pipeline (`docs/app-releases.md`).

| # | Check | Expected |
|---|---|---|
| 1 | Full update N → N+1 on Android 9 or 10, on Android 13, and on Android 14 or newer | Prompt appears, download completes, system installer opens, app restarts on N+1 |
| 2 | The same on the lowest supported Android version (API 24 to 27) | Same |
| 3 | First update on a device where "install unknown apps" is not granted to JOVX | The system asks for it; after allowing, the install continues or a second tap on "Update" works |
| 4 | An APK with the same package name signed with a **different** key, served as the update | Refused inside the app with the "file damaged" message; the file is deleted; the installer never opens |
| 5 | The server marks N+1 as REQUIRED | Full-screen wall; nothing underneath can be tapped or focused, including with TalkBack and a large font on a small screen; an open keyboard closes |
| 6 | Two failed attempts in a row (for example airplane mode during download) | "Download in browser" appears and opens the APK link, which downloads from the public releases repository |
| 7 | "Later" on an optional update | The card disappears and does not return for the same build; it returns for N+2 |
| 8 | The build number shown by the server for N+1 equals the app's own build number after updating | No further prompt on N+1 |
| 9 | Merged manifest of the release APK | One `AppUpdateFileProvider` with authority `{applicationId}.app_update`, using `@xml/app_update_file_paths`; `REQUEST_INSTALL_PACKAGES` present; no `READ_MEDIA_*` / `READ_EXTERNAL_STORAGE`; a `<queries>` entry for viewing `application/vnd.android.package-archive` |
| 10 | Member: during the download, switch the network off and on a few times | The bar waits and goes on by itself; it never falls back to zero; the megabytes shown keep growing |
| 11 | Member: "Stop download", then "Continue download"; repeat with the app closed in between | The download continues after the megabytes it had (after reopening the app the button reads "Update now" but still continues) |
| 12 | Update on a phone where another app opens APK files (SHAREit, a file manager), also when it is set as the default for them | The **system** installer opens, with no chooser, and the update installs |

## Seen on a device

- 2026-12-14, Member 2033 → 2034, Galaxy S24 Ultra (Android 16), weak connection: the download stopped at 2% and
  failed, and every new attempt started the 67 MB again from zero. Since then the Member download connects again
  by itself and continues after the bytes it has (checks 10 and 11). Not repeated on the phone yet.
- The same day it was reported that Android gave the downloaded file to SHAREit instead of the installer. That could
  not be confirmed: on that phone SHAREit registers nothing for APK files and the system installer is the only app
  that opens them. The apps now address the system's package installer by name anyway (`AppUpdateInstaller`,
  check 12) and no longer use `open_filex`. A full in-app install has still not been observed on a device.

## Configuration that must match

- The app accepts download links only under `JOVX_UPDATE_URL_PREFIX`
  (default `https://github.com/mohammad-al-ali/jovx-releases/releases/download/`, `lib/core/config/update_config.dart`).
  The backend's `RELEASES_DOWNLOAD_URL_PREFIX` must be the same value. If they differ, every offer is ignored
  silently, including required updates. In a debug or profile build the reason is logged as `[JOVX UPDATE] offer ignored: ...`.
- One signing key per app for every distribution channel. A copy installed from another channel with a different
  key (for example Google Play App Signing) cannot be updated from the releases repository.
- `REQUEST_INSTALL_PACKAGES` self-update is not allowed for apps distributed through Google Play. A Play build
  needs a flavor without the permission and without the update gate.

## Known limits

- A REQUIRED update is enforced by the app only: a device that cannot reach the update check keeps working on the
  old build. Real enforcement needs the API to refuse old builds.
- After "Later" there is no manual "check for updates" entry yet.
- The download runs inside the app, not as a system download: Android may pause it while the app is left in the
  background. It goes on when the app is back, and after the app was closed the next "Update now" continues
  from the bytes already stored. Only the Member app continues downloads; Admin still starts again from zero.
- Every update is the whole APK (about 67 MB for Member, both ARM architectures in one file). Smaller downloads
  need one APK per architecture, or patches between builds; neither exists yet.
