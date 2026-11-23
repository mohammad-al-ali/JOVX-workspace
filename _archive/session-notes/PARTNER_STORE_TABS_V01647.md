# JOVX Member v0.16.47 — Partner Store Tabs RC

Base: `JOVX-Flutter-v0.16.46-Partner-Store-Notifications-Reliability-RC`

## Scope
Only the member Partner Details experience was changed. Notification reliability work from v0.16.46 is preserved unchanged.

## Partner Details
- Replaced the embedded horizontal "Partner Store" section with a dedicated segmented tab experience.
- Tabs: `نظرة عامة` and `المتجر`.
- The Store tab is hidden when the partner has no published products.
- The Store tab shows all products linked by the existing `partnerId` relationship.
- Added partner-local product search.
- Added dynamic category chips based on the partner's actual catalog.
- Added sorting: recommended, price low/high, highest discount.
- Added a two-column lazy `SliverGrid` so large partner catalogs scale without a long embedded carousel.
- Product cards show image, name, effective/member price, discount, savings and out-of-stock state.
- Product taps keep the existing `StoreProductScreen` purchase flow.

## Safety
- No Supabase schema/API changes.
- No notification/Firebase code changes.
- No store catalog contract changes.
