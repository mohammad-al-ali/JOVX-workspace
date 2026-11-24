# JOVX Member v0.17.38+1738 — Precision Visual Fix

Base: `JOVX-Flutter-v0.17.37-Precision-Visual-Fix-RC.zip`
Scope: Visual/UI-only continuation. No business-logic, backend, API-contract, routing, data, membership, points, savings, family, orders, partners, ads, or dependency changes.

## Implemented

### Store — product image recovery
- Restored the proven catalog image-source order used before the visual-system regression: `primaryThumb` first, then `primaryImage`.
- Removed the nested network-fallback chain that was introduced during the visual pass.
- Kept a neutral local fallback only for genuine missing/broken media.
- No catalog/API/data-model changes.

### Store — product card overflow
- Tightened only vertical product-card spacing/padding.
- Reduced the spacing around the old/member price and savings row.
- Kept the existing two-column grid and product hierarchy.
- No overflow is intentionally hidden or clipped.

### Store — Dukan Al Hara banner
- Replaced the plain Dukan entry surface with the approved full-width promotional image.
- Asset: `assets/visual_identity/dukan_al_hara_banner_v01738.webp`
- Render ratio: `4.83:1`, matching the measured card footprint.
- Asset optimized to WebP (~121 KB) and retains accessibility semantics.
- Existing tap behavior and Grocery route are unchanged.

### Account — profile avatar balance
- Avatar increased from 60px to 68px (~13%).
- Camera control increased proportionally.
- Reclaimed the same vertical pixels from hero padding/gaps so the hero does not grow materially taller.
- Name, membership ID, membership status, savings, points, and days remaining remain unchanged.

## Preserved without redesign
- Home Hero
- Partners grid and prior overflow fix
- Member Card / QR experience
- Bottom Navigation
- Startup flow with Nasef/Abu Watan selection removed
- Savings icon cleanup (no Piggy Bank icons)

## Static audit
- Dart files scanned: 214
- Delimiter / structural issues: 0
- Changes in `data/domain/controller/network/backend` layers: 0
- Piggy/Savings-pig icon references in Member UI: 0
- Nasef / Abu Watan references in onboarding/auth/startup: 0
- Version metadata synchronized to `0.17.38+1738`
- Dukan banner included and referenced from the Store presentation layer.

## Runtime verification still required
This environment does not include Flutter/Dart tooling, so no Gradle/Flutter build was run. Device verification should confirm:
1. the real Store product image renders again;
2. the product card no longer shows `BOTTOM OVERFLOWED`;
3. Dukan banner crop/readability is correct on-device;
4. Account avatar balance looks correct at actual device density.
