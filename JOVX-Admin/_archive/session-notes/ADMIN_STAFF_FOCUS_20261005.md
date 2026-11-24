# Four administrator accounts and focused home — 0.12.61+182

## Owner request and implementation

- Created DH1 (grocery), MN2 (points store), SH3 (products/partners) and SC4 (membership/cards/customer support). Each has the existing super_admin role; no capability was restricted by focus.
- Focus and unique uppercase login usernames are server-owned columns on jovx_staff. Existing self-read RLS remains unchanged; no client write policy or public privilege was added. Focus is never used for authorization.
- Admin login accepts a username with a 12–128-character password, normalizes username casing, retains the rate limits and checks active staff assignment before verifying credentials. Legacy phone/PIN handling remains compatible, although the former administrator's access has been revoked.
- Login and admin-console overview return the same focus identity, which survives session restore. The client opens the assigned home queue first, shows direct links for the responsible area, and adds static soft gold emphasis to assigned navigation/chips/shortcuts. All other tabs and actions remain reachable. Existing brand assets, colors and fonts are preserved.
- Four unique random passwords were generated and delivered in a separate private credentials file. Passwords, sessions and provisioning credentials are not included in source or the Android Studio ZIP.

## Live account rotation

- The pre-change inventory had one administrator. Its Auth identity was separate from the protected Member identity for JVX-000001.
- Created and tested all four accounts through the actual internal-admin-login and admin-console endpoints. Each returned super_admin, its requested username and correct focus. Wrong-password rejection also passed.
- After verification, the old Auth login was banned and its password randomized, its internal login was revoked, its device tokens invalidated, its refresh tokens/sessions removed, and its jovx_staff row deleted in a guarded transaction. The historical profile/Auth reference is retained because prior operations reference it; it is not an enabled administration account.
- Final inventory: four active staff rows, zero old staff rows, zero old sessions. An audit event records the rotation without secrets.
- Temporary one-use provisioning was authenticated with a random expiring credential and removed after rotation. The permanent deployed internal-admin-login v6 contains only index.ts and credentials.mjs; admin-console is v10. No plan upgrade or paid resource was enabled.

## Validation and limits

- Full Flutter run: 167 passed (166 permanent plus one temporary visual test); strict analysis reported no issues. Two backend credential-normalization tests passed.
- Rendered all four homes and assigned workspaces at 390×900 and 320×850 with 1.6 text scale. No rendering exceptions. Previews use synthetic data.
- Security advisors were reviewed: no finding for the changed jovx_staff columns/policy. Existing unrelated findings include two partner SECURITY DEFINER views, existing callable RPCs, and disabled leaked-password checks; this change does not claim to resolve them. Reference: https://supabase.com/docs/guides/database/database-linter?lint=0010_security_definer_view
- No APK build or physical-device test here. Use the new source package; the former six-digit-only client cannot accept these passwords.

## Member-card reset is pending scope clarification

No Member data was reset or deleted. Inventory remains 57 memberships, 58 digital card records, and 9 physical inventory cards. The protected membership JVX-000001 belongs to محمد عبد الرحمن المحمد and retains one card.

Other memberships are connected to 3 financial transactions, 40 points ledger entries and 1 store order. Card cancellation/removal, membership deletion, balance zeroing and history deletion are different operations; the owner's intended reset scope must be clarified before that destructive second stage. The preserved membership and its related data must remain outside every deletion scope.
