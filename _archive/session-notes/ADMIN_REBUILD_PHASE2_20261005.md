# Admin rebuild — phase 2: Membership management

The owner explicitly authorized phase 2 after completing Home. Stop after this phase; Store management, Rewards, and Records require separate confirmation. The final Android Studio source ZIP remains due after all five phases.

## Delivered

- Renamed the main destination to إدارة العضوية. Three inline sections: Members, Cards, and Membership requests; requests contain applications and renewals. Removed the old summary/shortcut widget layer.
- Members search by name, phone, or membership number on the server, with status filtering before pagination (50 rows). A 350 ms debounce and response revision guard prevent outdated results replacing newer searches. Errors offer retry rather than a false empty result. Only the selected section loads; toolbar sync refreshes it.
- Member profiles organize data, digital/physical cards, family, and Saturday–Friday transaction records. Renewal review from a profile is scoped to that membership. Suspension/resumption stays behind existing permissions and confirmation.
- Adding a primary member issues the existing phone-bound activation code; the recipient completes registration in the Member app. This does not create an immediately active account. Family invitations use the existing activation lifecycle, capacity enforcement, expiry and duplicate checks, and record the authenticated staff actor in an additional audit event. Codes can be copied; the app does not send messages automatically.
- Card inventory retains scanning, manual entry, generation and existing actions with simpler visible filters. Membership application/review permissions and renewal collection confirmation remain enforced.
- Original logo asset, color tokens and fonts are unchanged. The centered shell brand and left account/sync controls remain. Navigation height accommodates larger accessibility text; family invitation status reads بانتظار التفعيل.

## Backend

- Added migration `20261005101657_admin_membership_workspace_v1.sql` with service-role-only, staff-checked RPCs for member search, family invitations and member-scoped renewals. No new public table access.
- Applied the migration to production project `mxtyrcxofcswcrfcjvaf` and deployed existing `admin-member-details` version 5 with JWT verification. Existing detail requests remain supported; explicit workspace actions route to the new handler.
- A separate endpoint deployment was rejected by the project's function count limit. No new endpoint or subscription change was made; the existing details endpoint was extended instead.

## Validation and limits

- Full Flutter suite: 129 permanent tests plus one temporary rendered visual QA test passed. Strict Flutter analysis: no issues. Final focused membership/visual rerun: 9 tests passed.
- Seven Node handler tests passed, covering authentication, roles, input validation, trusted actor identity, phone normalization, code hashing, capacity errors, renewal scoping and legacy route dispatch.
- Production SQL checks verified search, service-role execution and restricted grants. Transactional invitation checks verified audit actor, pending-invite reissue and invalid actor rejection; all test writes were rolled back, and no synthetic invite remained.
- Inspected real Flutter RTL renderings at 390×900 and 320×850 with 1.6 text scale. Preview data are synthetic. No new findings for these RPCs in the database security advisor; existing unrelated findings remain outside this phase.
- No Member app edits, APK/device test, release, cloud build or final ZIP in this phase. Existing profile history endpoint limits remain unchanged. Other main sections retain their previous content until their phases; the final five-tab integration is still pending.

## Next phase — requires owner confirmation

3. إدارة المتجر

Then 4. المكافآت, and 5. السجلات plus final five-tab integration and Android Studio source ZIP.
