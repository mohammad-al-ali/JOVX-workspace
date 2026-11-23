# JOVX Member v0.17.39+1739 — Orders Tracking Banner Precision

## Base
- Successor of `JOVX-Flutter-v0.17.38-Store-Dukan-Avatar-Precision-RC.zip`
- Visual/UI-only change.

## Approved change
Replaced the compact text-based `طلباتك وتتبع التوصيل` quick-action card in Store with the newly approved visual banner, aligned with the `دكان الحارة` promotional-card language.

### Asset
- `assets/visual_identity/orders_tracking_banner_v01739.webp`
- Optimized WebP: 1640 × 400 px, aspect ratio 4.10:1, ~45 KB.
- Adapted from the approved delivery-tracking artwork while preserving the main Arabic title, delivery-tracking phone visual, parcel imagery, mint/evergreen palette, and local visual tone.

### Store implementation
Modified only:
- `lib/features/store/presentation/store_screen.dart`

Behavior retained:
- The whole banner remains tappable and uses the existing `onPressed` path.
- Member/non-member accessibility semantics remain descriptive.
- Existing active-order state is preserved as a small dynamic badge above the banner (`قيد التوصيل`, `جاهز للاستلام`, etc.).
- No order, delivery, routing, API, or data logic was changed.

## Version metadata
Synchronized to:
- `0.17.39+1739`

## Static audit
- Dart files scanned: 214
- Structural delimiter errors: 0
- Changes in data/domain/controller/network/backend layers: 0
- New banner asset is valid WebP and is covered by the existing `assets/visual_identity/` pubspec asset directory.

## Not changed
- Home / Home Hero
- Card
- Account
- Partners
- Dukan Al Hara banner
- Product image fixes from v0.17.38
- Bottom navigation
- Business Logic
- Backend / APIs
- Routing
- Orders / delivery rules

## Runtime note
No Gradle/Android/dependency work was performed. Device visual verification remains the release gate for the final in-app crop/height.
