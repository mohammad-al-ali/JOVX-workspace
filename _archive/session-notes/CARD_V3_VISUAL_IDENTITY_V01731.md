# JOVX Member v0.17.31 — Card V3 Visual Identity

## Scope
Rebuilt the Member "بطاقتي" tab to match JOVX Visual Identity V3 while preserving the existing scan-token security model and backend contracts.

## Implemented
- Added V3 JOVX header and Arabic-first page hierarchy.
- Rebuilt membership card as a single Evergreen surface with subtle signature geometry.
- Integrated the existing ephemeral QR token inside the membership card; no permanent raw credential is exposed.
- Added member name, member number + copy action, plan name, membership state, expiry date, and remaining days.
- Added responsive QR sizes for narrow devices.
- Added family overview using the existing `member-family` endpoint; shows real family names/statuses only.
- Added action to open the existing Family management screen.
- Added real usage summary from SavingsSnapshot + authoritative points balance.
- Added JOVX V3 safety notice.
- Kept SYP display LTR-stable.
- Added graceful loading, expiry, network failure, and QR-refresh states.

## Data integrity
No fake join date or sample member/family data was added. The current MemberSnapshot does not expose membership start/join date, so the design uses state + expiry + days remaining instead.

## Version
`0.17.31+1731`
