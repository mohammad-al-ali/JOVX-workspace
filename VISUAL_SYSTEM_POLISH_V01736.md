# JOVX Member — Visual System Polish v0.17.36

## Release
- Base: `JOVX-Flutter-v0.17.35-Build-Fix2-RC.zip`
- Base version: `0.17.35+1735`
- Successor: `0.17.36+1736`
- Target artifact: `JOVX-Flutter-v0.17.36-Visual-System-Polish-RC.zip`
- Scope: Visual/UI only
- Creative direction: **Evergreen Intelligence**
- Base ZIP SHA-256: `9f801cb0c8cf714b80b246ca48e0d02e73af5803baa78c34ce796da6c01bba40`

## Guardrails respected
No business rules, API contracts, backend code, repository/domain models, routing contracts, membership rules, points logic, savings logic, family logic, ordering logic, partner logic, ad logic, Firebase configuration, Gradle files, or dependency versions were changed.

Only visual presentation files plus release-version metadata/tests/gates were touched.

## Shared visual system
### Typography
- Tightened display, page-title, section-title, card-title, body, label, and numeric-display scale.
- Kept `IBM Plex Sans Arabic` as the centralized approved type family with existing platform fallbacks.
- Reduced unnecessary visual jumps between screen titles and card titles.

### Elevation
- Softened hero/card/floating shadows.
- Removed visually heavy floating treatment from Product Details hero.
- Premium effect now comes mainly from spacing, contrast, and hierarchy.

### Component metrics
- Bottom navigation compacted and normalized.
- Shared top-brand/header height normalized toward 56dp.
- Form/list padding reduced for higher information density without crowding.

### Icon system
- Top-level navigation standardized on Material outline/filled pairs.
- Target screens no longer use mixed Phosphor icons.
- Filled icons are reserved mainly for selected/active states.

### Image system
Added:
`lib/core/widgets/jovx_media_frame.dart`

It introduces:
- `JovxMediaPolicy`
- crop/fit policy
- focal alignment control
- reusable aspect-ratio frame

Presets:
- Partner cover: 4:3 / cover
- Product grid: 4:3 / cover
- Product detail: 1:1 / contain

This allows future image tuning through `fit` and `alignment` without rewriting screen layout.

## New visual asset
Added:
`assets/visual_identity/home_value_hero_bg.png`

Properties:
- 1600×800
- Evergreen base
- subtle Emerald/Mint geometric X signature
- very restrained Warm accent
- no baked text
- no baked numbers
- no counters or progress indicators

The same asset is also reused subtly in the Account hero to keep the product visually related without introducing another decorative style.

---

# Screen changes

## Home
Modified:
- `lib/features/home/presentation/home_v3_widgets.dart`
- `lib/features/daily_rewards/presentation/daily_reward_home_card.dart`

Changes:
- Hero changed to decorative background image + real dynamic Flutter overlay.
- Reduced hero internal height/density.
- Reduced membership ring size.
- Tightened savings hierarchy and secondary metrics.
- Reduced decorative noise and live-painter geometry.
- Removed obsolete Hero geometry painter after switching to the static decorative asset.
- Nearby partner rows made more compact.
- Location prompt density reduced.
- Daily reward card reduced in height and icon size.
- Daily reward decorative gradient removed; it now uses a solid Evergreen surface.
- Warm accent remains limited to reward/value signals.

Business behavior unchanged.

## Store
Modified:
- `lib/features/store/presentation/store_screen.dart`
- `lib/features/store/presentation/store_modern_widgets.dart`
- `lib/features/store/presentation/store_widgets.dart`

Changes:
- Removed the oversized legacy Store hero from the live layout.
- Standardized centered JOVX header and compact actions.
- Orders/tracking moved earlier in visual hierarchy.
- Dukkan entry preserved, but compacted.
- Search remains the dominant control; favorite/filter controls are secondary.
- Categories converted/kept as compact horizontal chips.
- Reduced card radius and shadows.
- Product cards now use unified media policy.
- Product favorite state uses Evergreen rather than red/gold visual noise.
- Product image fallback is a clean solid brand surface instead of decorative gradient.
- Single-result state now renders as a full-width product card instead of floating in a half-empty two-column grid.
- Multi-result state remains a consistent two-column grid.
- Removed unused legacy Store hero classes.

Business behavior, cart/order/navigation callbacks, filters, favorites, and catalog logic unchanged.

## Product Details
Modified:
- `lib/features/store/presentation/store_product_screen.dart`

Changes:
- Centered page title.
- Product image uses unified Product Detail media policy.
- Removed unnecessary heavy shadow around media.
- Reduced excessive outer radius/white framing.
- Product name and price hierarchy tightened.
- Price panel changed from gradient to a solid soft-green surface.
- Seller/pickup info tiles made smaller and more disciplined.
- Description/spec typography normalized.
- Availability block spacing reduced.
- Primary Add-to-cart CTA reduced slightly in height while remaining dominant.
- Secondary points CTA kept visibly secondary.

No product pricing, stock, cart, fulfillment, or points behavior changed.

## Partners
Modified:
- `lib/features/partners/presentation/partners_screen.dart`

Changes:
- Standardized JOVX top header and page intro.
- Location reduced to a small supporting control.
- Large category tiles replaced by compact horizontal category chips.
- Filter / Sort / Map row compacted.
- Partner cards use unified 4:3 media frame.
- Partner cover crop/alignment can now be tuned centrally.
- Card content reduced to name, category/subtitle, distance, discount, favorite.
- Removed operations/open-state visual overload from grid cards while preserving underlying data/business behavior.
- Favorite styling normalized to Evergreen.
- Discount badge simplified.
- Partner fallback imagery changed to a clean solid brand surface.
- Removed obsolete metadata separator visual class.

Partner details, favorites, map logic, sorting/filtering, and routing unchanged.

## Card / بطاقتي
Modified:
- `lib/features/card/presentation/card_screen.dart`

Changes:
- Top header normalized to 56dp.
- Screen-title scale reduced slightly.
- Membership card spacing tightened.
- QR panel and QR size reduced modestly.
- Name/member number/status/expiry hierarchy improved.
- Decorative X opacity reduced.
- Family area reduced in height and avatar/chip density.
- Usage Summary metrics compacted and balanced.
- Security note compacted.

QR generation, membership identity, family behavior, statistics, and security logic unchanged.

## Account / حسابي
Modified:
- `lib/features/profile/presentation/profile_screen.dart`

Changes:
- Replaced oversized standalone title with shared page-intro hierarchy.
- Profile hero converted from a multi-color glow/gradient treatment to an Evergreen-led surface with subtle shared X artwork.
- Avatar reduced in size.
- Camera action reduced and softened.
- Added compact membership-status chip using existing membership state.
- Savings / Points / Days metrics are now simple in-hero metrics instead of three mini-cards inside a large card.
- Repeated gold treatment removed from list icons.
- Membership-value actions remain clean ListTiles within one grouped surface, not separate floating cards.

Profile/account, avatar actions, navigation, family, rewards, orders, and diagnostics behavior unchanged.

## Bottom Navigation
Modified:
- `lib/core/widgets/jovx_premium_bottom_nav.dart`

Changes:
- Unified 5-tab icon family.
- Outline for inactive, filled for active.
- Mint selected background reduced to a compact rounded rectangle.
- Emerald active indicator retained.
- Label sizes/weights normalized.
- Top radius and shadow reduced.

Tab indices/routing remain exactly:
0 Home / 1 Partners / 2 Store / 3 Card / 4 Account.

---

# Design files modified
- `lib/core/design/jovx_component_metrics.dart`
- `lib/core/design/jovx_shadows.dart`
- `lib/core/design/jovx_theme.dart`
- `lib/core/design/jovx_typography.dart`
- `lib/core/widgets/jovx_v3_chrome.dart`
- `lib/core/widgets/jovx_premium_bottom_nav.dart`

# New component
- `lib/core/widgets/jovx_media_frame.dart`

# Screen/presentation files modified
- `lib/features/home/presentation/home_v3_widgets.dart`
- `lib/features/daily_rewards/presentation/daily_reward_home_card.dart`
- `lib/features/store/presentation/store_screen.dart`
- `lib/features/store/presentation/store_modern_widgets.dart`
- `lib/features/store/presentation/store_widgets.dart`
- `lib/features/store/presentation/store_product_screen.dart`
- `lib/features/partners/presentation/partners_screen.dart`
- `lib/features/card/presentation/card_screen.dart`
- `lib/features/profile/presentation/profile_screen.dart`

# Version metadata synchronized
- `pubspec.yaml`
- `lib/core/config/jovx_config.dart`
- `lib/core/diagnostics/jovx_build_info.dart`
- `PREINSTALL_GATE_WINDOWS.ps1`
- `RELEASE_GATE_WINDOWS.ps1`
- existing version assertion tests

No dependency version was changed.

---

# Static visual audit

| Check | Result | Notes |
|---|---|---|
| Typography hierarchy | PASS | Shared scale tightened and screen hierarchy normalized |
| Approved color roles | PASS | Evergreen/Mint dominant; Warm accent limited |
| Icon consistency | PASS | No Phosphor icons remain in the targeted top-level screens |
| Card radii | PASS | Large 28–32px visual-card radii removed from targeted screens; pills remain where semantically appropriate |
| Shadows | PASS | Heavy floating shadows reduced |
| Gradients | PASS | Decorative card gradients removed; only two subtle image-legibility overlays remain on Store/Partners media |
| Image ratios | PASS | Unified Partner/Product media policies introduced |
| CTA hierarchy | PASS | Product Details retains one dominant purchase CTA; secondary actions remain subordinate |
| Single-result Store layout | PASS | Full-width result avoids large half-empty grid state |
| RTL-safe alignment | PASS (static) | Directional alignment retained; no forced LTR layout changes except existing numeric/ID semantics |
| Bottom navigation | PASS | One shared icon/spacing/active-state system |
| Backdrop blur/glass | PASS | No BackdropFilter / blur added in targeted screens |
| Fixed-height risk | PASS (static) | No new large hard-coded content heights; one existing 330dp loading skeleton remains |
| Dart delimiter integrity | PASS | 149 Dart files scanned; 0 delimiter-balance failures |
| Business/data/domain/backend changes | PASS | 0 changed files in backend, data, domain, controller, or routing layers |
| Version metadata | PASS | Active metadata synchronized to 0.17.36+1736 |

## Validation limitation
The working environment used for this visual pass does not expose a Flutter/Dart SDK binary, so `flutter analyze`, widget tests, and a release build were not executed here. No Gradle/Firebase/dependency remediation was attempted. Static source integrity and scope checks were completed instead.

---

# Remaining visual risk
The largest remaining variable is real production imagery. The UI now exposes centralized crop/fit/alignment control, but individual partner/product photos may still need focal-point tuning once real media is loaded. That should be handled through media policy/alignment, not by redesigning the cards again.

# Final scope statement
This release is a visual-system successor, not a feature release. It intentionally preserves all existing working business behavior and focuses on consistency, simplicity, image discipline, hierarchy, and the Evergreen Intelligence identity.
