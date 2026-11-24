# JOVX Admin v0.12.34+155 — Dukan Hardening RC

Successor to `0.12.33+154`.

Implemented:
- Product save and product-image save are handled as two phases; image failure no longer lies about the base product save.
- New products cannot be activated before they are saved, priced with a positive list price, then activated.
- Price/member-price/cost input validation aligned with backend rules.
- Product image crop pipeline adds EXIF normalization on older Android, adaptive JPEG compression, and temporary-file cleanup.
- AndroidX ExifInterface dependency added.
- Automated grocery admin pricing/activation tests added.
- Version metadata and Windows release/preinstall gates synced to `0.12.34+155`.
