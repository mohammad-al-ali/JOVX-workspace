# JOVX Production Identity — v0.16.68 RC

Implemented without changing business logic:

- Android application ID / namespace: `com.jovx.app`
- Visible app name: `JOVX`
- Version identity normalized to `0.16.68+1668`
- Official JOVX launcher artwork integrated for legacy launcher icons
- Adaptive Android icon added with JOVX deep-green background and gold mark
- JOVX branded splash screen for legacy Android and Android 12+
- Round launcher icon added
- Map user-agent package names updated to the final application ID
- Generic notification bell replaced with a JOVX mark asset

## Firebase migration gate

The source build previously used a Firebase Android app registered as `com.jovx.jovx_flutter_clean`.
The original configuration is preserved as:

`android/app/google-services.old-package.json`

For this RC, `google-services.json` has been made package-compatible with `com.jovx.app` so Gradle can resolve the client entry, but the Firebase Console still needs a real Android app registration for `com.jovx.app` and a freshly downloaded `google-services.json` before Production release. Push notifications must be revalidated after that replacement.

Do not publish this RC to Google Play Production until the Firebase registration is completed and push/cold-start notification tests pass.
