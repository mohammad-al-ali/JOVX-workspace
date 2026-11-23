# JOVX Member v0.16.82 — Home V2 Dark Polish RC

- Home background changed to a deep emerald gradient based on the approved concept (`#01271C` → `#063B2C` → `#011F18`).
- Notification icon adapted for the dark header.
- Savings hero compressed roughly 15–20% to improve first-screen density.
- Hero secondary insight changed from monthly transaction count to the top saving partner.
- Monthly savings is validated from dated transaction rows when available, with server summary fallback.
- Top-saving partners are aggregated by canonical merchant name so legacy/duplicate partner IDs do not create duplicate merchant rows.
- Bottom content padding increased so AppShell navigation no longer obscures Home content.
- No backend schema or API endpoint changes.
