# Admin rebuild — phase 5: Records and final source package

The owner authorized السجلات after Rewards. All five requested phases are implemented. Version: 0.12.60+181.

## Delivered

- Replaced the root summary/shortcut screen with three direct, capability-filtered record sections: financial transactions, administrative activity, and account deletion requests. The toolbar refresh targets the selected register. Only visited sections load; their query, week and filter selections survive navigation.
- Added a week selector, Arabic-normalized search, status/category chips and a single reset action. All supplied records remain accessible, including older weeks and undated entries. Default view is all returned weeks, grouped Saturday through Friday in Syria time; older pending deletion requests expand automatically.
- Financial totals use only confirmed filtered records and exclude reversed/cancelled transactions, including a reversal attached to an otherwise confirmed row. Record details expose identifiers, amounts and reversal reason. No reversal or monetary write action was added.
- Administrative activity uses the existing action/entity translations. Search also matches visible Arabic translations. Technical identifiers and the action code are in optional record details.
- Deletion requests retain server-side status filtering. Older responses cannot replace a newer status result, failed status changes do not display the preceding status's rows, and pending requests are correctly labelled معلقة. The screen remains review-only and does not introduce final account deletion.
- Read failures have retry actions. Retained financial/audit rows are explicitly marked potentially stale. A scope note explains that filters and totals apply to the records returned by the server, may not cover the entire selected week/history, and do not constitute persisted accounting approval.
- Standalone legacy destinations reuse the same register components; existing factory and permission contracts remain compatible. The five main administrator tabs, original branding and toolbar positions remain as agreed.
- Incremented pubspec/AdminConfig/Windows gate versions together. Corrected previously inconsistent release-gate version checks. No dependency, signing policy or native toolchain change.

## Validation

- Full Flutter suite: 161 passed, comprising 160 permanent tests plus one temporary RTL visual QA test.
- Ten phase 5 tests cover the Syria Friday/Saturday boundary, undated records, confirmed-only totals, normalized Arabic search, lazy reads and scoped refresh, role restrictions, stale/error states, racing deletion filters, week reset, details and disposal during a request.
- Strict Flutter analysis: no issues. Git whitespace check passed.
- Actual Flutter screens rendered at 390×900 and 320×850 with 1.6 text scale. Financial, activity and deletion views were inspected; no rendering exceptions. Preview data are synthetic.
- The Android Studio package includes the tested source and original Android wrapper/configuration/assets, with generated machine-local files excluded. See BUILD_ANDROID_STUDIO_AR.txt for local build and final device checks.
- No backend change/deployment, live data mutation, notification send, Member edit, CI/cloud build, APK build or physical-device verification in this phase. Server response limits remain unchanged. This is a source package for local Android Studio building, not a verified installable APK.
