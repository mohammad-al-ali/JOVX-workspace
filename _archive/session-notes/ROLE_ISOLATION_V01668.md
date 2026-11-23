# JOVX v0.16.68 — Role Isolation

## Flutter
- Member login refuses to persist any session unless the backend response contains a real `member_number`.
- Existing pre-v0.16.68 member sessions are validated once after upgrade; a proven non-member session is cleared, while transient network failures never force logout.
- Dedicated Partner login is restored under “Other login methods”.
- Courier login remains isolated in its dedicated route.

## Backend (already deployed)
- `internal-member-login` v5: correct PIN is authenticated first, then the account must own a real membership before any Member session is returned.
- Membership status is not used as the role check; expired/suspended members remain members and are not misclassified as partner/courier accounts.
- `internal-member-reset-pin` v3: member recovery is restricted to users who actually own a membership.

## Verification notes
- Live database review confirmed partner-only accounts exist in the shared auth table, matching the original failure mode.
- Family memberships have real member numbers, so the migration validation does not reject family accounts.
- Flutter SDK is not installed in the packaging environment, so local `flutter test` / APK build must still be run on the development machine before promoting this RC to Official.
