# JOVX — Final External Release Gate

Everything in this file is intentionally deferred until the final release-machine step. These are not open product-development tasks.

## 1. Firebase Android registration — COMPLETED

The Android app `com.jovx.app` is now registered in the existing JOVX Firebase project.

Installed config:
- project_id: `jovx-app`
- package_name: `com.jovx.app`
- mobilesdk_app_id: `1:590190391452:android:a6edd2fc307d54944dbd59`

The remaining Firebase validation is runtime-only: confirm FCM delivery/tap routing on the final signed build.

## 2. Production upload keystore — BLOCKING final signed AAB

Create and securely back up the JOVX upload keystore. Configure either:
- `android/key.properties`, or
- `JOVX_KEYSTORE_PATH`, `JOVX_KEYSTORE_PASSWORD`, `JOVX_KEY_ALIAS`, `JOVX_KEY_PASSWORD`.

The project refuses Release builds that are unsigned or point to Android's debug keystore.

## 3. Supabase Auth leaked-password protection — intentionally deferred

Supabase Security Advisor reports leaked-password protection as disabled. JOVX currently authenticates internal roles with six-digit PIN credentials, so enabling global leaked-password checks without a migration test could reject existing/temporary PIN flows. Do not enable it blindly before release. Keep the current per-IP/per-identifier rate limits and role isolation, and revisit leaked-password protection only together with a future credential-model upgrade.

## 4. Run the real release gate on Windows

From the project root:
`RELEASE_GATE_WINDOWS.bat`

The gate will:
- verify Flutter >=3.47 stable;
- verify identity/version/API/Firebase/signing;
- scan for release secrets and cleartext endpoints;
- run `flutter doctor -v`;
- run `flutter clean` and `flutter pub get`;
- require the generated `pubspec.lock`;
- run `flutter analyze --fatal-infos --fatal-warnings`;
- run `flutter test`;
- build the signed Release AAB;
- verify the AAB signature;
- emit AAB SHA-256 and a release-environment record.

Expected final artifact:
`release-output/JOVX-Member-v0.16.70+1670-release.aab`

## 5. Google Play Internal Testing

Upload the signed AAB to **Internal testing** first. Do one final smoke pass on the Play-installed build:
- first install + onboarding;
- primary login and card scan;
- family login;
- partner and courier role isolation;
- notification arrival + tap routing;
- partner/catalog/store/order flow;
- savings/points/daily rewards;
- courier active-trip foreground location;
- account-deletion request creation (do not complete on a real account).

Only after this pass should the release be promoted to Production.
