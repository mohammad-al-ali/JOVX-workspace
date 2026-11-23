# JOVX Member Card Final Polish — v0.16.31

This release candidate closes the Member Card review on top of v0.16.30 Official.

## Functional fix
- Membership days now derive from the real `expires_at` timestamp when available instead of trusting a stale cached day count.
- Member snapshot/cache now persist `expires_at`, `family_slots`, and Arabic plan name.
- Opening/refreshing the digital card refreshes the member snapshot together with the secure scan token.
- Pull-to-refresh is enabled on the card page.

## Visual polish
- Arabic membership status (`فعّالة` instead of `active`).
- `أيامك` changed to `يوم متبقٍ`.
- Plan name is surfaced on the premium card.
- Expiry date and family allowance are shown in a compact membership strip.
- Secure QR timer is rendered as a compact status pill.
- Security copy is shorter and clearer.

## Backend contract
- Platinum plan is configured as 6 calendar months.
- Platinum family allowance is 5 members.
- No changes to QR security, transaction logic, savings, points, or partner redemption flow.
