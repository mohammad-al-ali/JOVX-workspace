# JOVX Member — Precision Visual Fix v0.17.37

## Release
- Source: `JOVX-Flutter-v0.17.36-Visual-System-Polish-RC.zip`
- Successor: `JOVX-Flutter-v0.17.37-Precision-Visual-Fix-RC.zip`
- Version: `0.17.37+1737`
- Scope: Visual/UI precision fixes only, plus the explicitly authorized removal of the assistant-choice step from onboarding.

## P0 fixes

### Partners — RenderFlex / bottom overflow
- Replaced the fixed 202px partner-card grid extent with a responsive extent calculated from the actual grid-cell width, the approved 4:3 cover ratio, and a content budget.
- Kept the two-column grid on normal phone widths and one column only on very narrow widths.
- Preserved two-line partner names with ellipsis.
- Made the distance row text flexible so long/unknown distance text cannot force horizontal or vertical overflow.
- Preserved discount/favorite badges and 4:3 imagery.

### Store — product image and oversized single-result card
- Removed the special case that stretched a single product card to full content width; one result now uses the same two-column grid geometry as other catalog results.
- Product image loading now prefers the canonical `primaryImage`, then falls back to `primaryThumb`, then a local product asset when available, then a neutral Soft White placeholder.
- Removed the large empty Mint loading block behavior from the product-card image fallback.
- Preserved existing image rotation, network cache, favorite, discount, price and product logic.

### Savings iconography cleanup
- Removed all `Icons.savings_outlined` / Piggy Bank-style icons from the app code.
- Savings/value metrics now use `Icons.account_balance_wallet_outlined`.
- Savings/transaction-history contexts use `Icons.receipt_long_outlined` where appropriate.
- No dollar/coin-heavy replacement system was introduced.

### Onboarding — remove Nasef / Abu Watan choice
- Removed the assistant selection page from onboarding.
- Removed onboarding dependency on `personalAssistantChosen` / `personalAssistantKey`.
- Onboarding is now a direct two-step JOVX flow: Discovery -> Rewards -> Start.
- Removed the assistant cards, names, images and adoption CTA from the onboarding source.
- No replacement mascot was added.
- Existing hidden/future personal-assistant code and assets outside startup were intentionally retained.
- Root routing, login routing and controller/business logic were not changed.

## P1 precision fixes

### Home — location activation card
- Reduced vertical padding.
- Reduced location icon container from 40 to 36 and icon from 21 to 19.
- Reduced CTA padding and internal spacing.
- Existing nearby-partners state and Home Hero were left unchanged.

### Account — profile hero
- Reduced hero vertical padding.
- Reduced avatar from 66 to 60 (~9%).
- Reduced camera control and avatar fallback sizes proportionally.
- Reduced vertical gaps above the metric row.
- Preserved name, membership ID/status, savings, points and days remaining.

### Product Details — compacting
- Reduced reserved ListView bottom padding from 124 to 84.
- Tightened spacing between image/badges/title/price/info sections.
- Tightened spacing before the availability card.
- Product name, pricing, discounts, seller, pickup, availability and Add-to-Cart behavior were not changed.

## Preserved without redesign
- Home Hero / `قيمتك مع JOVX`
- Member Card / QR structure
- Bottom Navigation visual system
- Business logic and calculations
- Backend/API contracts
- Partner/store/order data models
- Routing outside the explicitly authorized onboarding assistant-step removal

## Modified source areas
- `lib/features/partners/presentation/partners_screen.dart`
- `lib/features/store/presentation/store_screen.dart`
- `lib/features/store/presentation/store_widgets.dart`
- `lib/features/store/presentation/store_product_screen.dart`
- `lib/features/home/presentation/home_v3_widgets.dart`
- `lib/features/profile/presentation/profile_screen.dart`
- Savings-icon-only changes in member/account/family/notifications/orders surfaces
- `lib/features/onboarding/presentation/onboarding_screen.dart`
- Version metadata / release checks / version expectation tests

## Static audit
- Dart files scanned: 214
- Delimiter/bracket structural errors: 0
- Piggy/Savings Material icon references (`Icons.savings*`): 0
- Startup/onboarding refs to Nasef / Abu Watan / assistant-choice assets/state: 0
- Changed `data/`, `domain/`, controller or network source files vs v0.17.36: 0
- Version metadata synchronized to `0.17.37+1737`
- No change to `main.dart`, root router, backend, API endpoints or app controller

## Runtime validation status
Flutter/Dart SDK is not available in the current execution environment, so `flutter analyze`, emulator rendering and live network image validation could not be run here.

The structural causes visible in the supplied device screenshots were corrected, but this remains an RC until device validation confirms:
1. No partner-card overflow on the target phone.
2. Product image renders from primary image or thumbnail fallback.
3. Product card remains compact with one catalog result.
4. New-user onboarding goes directly through the two JOVX pages with no assistant selection.

Do not promote this RC to Final until those four checks pass on-device.
