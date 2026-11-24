# JOVX Admin v0.12.1 — New SYP Build Fix RC

- Audited the Admin currency migration independently from Member.
- Admin does not use `JovxEndpoints.marketPulse`; the Member endpoint issue is not present here.
- Kept ad agreed-price storage as `int?` end-to-end instead of converting currency storage units to `double?`.
- Hardened JOVX product monetary validation before repository calls.
- Preserved the 100 storage units = 1 current SYP currency contract.
- No backend values or historical rows are rewritten.
