# Firebase Android Registration — v0.16.70

Date: 2026-08-24

- Firebase project: `jovx-app`
- Android package: `com.jovx.app`
- Genuine mobilesdk_app_id: `1:590190391452:android:a6edd2fc307d54944dbd59`
- `android/app/google-services.json` replaced with the Firebase-downloaded production registration file.
- The file also contains the legacy Android client for `com.jovx.jovx_flutter_clean`; Google Services selects the client matching the current application ID `com.jovx.app`.
- Final runtime validation still required on the signed build: FCM token registration, foreground/background delivery, and notification tap routing.
