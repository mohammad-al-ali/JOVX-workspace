# Member UI polish and pickup-only Store — 2026-10-01

- Member and Admin Android launcher art refreshed separately from in-app, splash and notification branding. Density-specific legacy icons and inset adaptive foregrounds preserve each app mark.
- Home, Partners, Store, My Card and Watch & Earn share the centered JOVX wordmark and 64px toolbar; equal action slots prevent horizontal jumps.
- Home points and membership metrics keep gold/mint colors with gradients and equal heights, including the stacked accessibility layout.
- Points Store uses an optimized 2:1 banner with native IBM text and live balance/value. Layout can grow for large text. Weekly history remains in the toolbar.
- Partner Store checkout offers branch pickup only for eligible physical products. Delivery-only products and disabled pickup are rejected, including stale saved delivery preferences. Digital payment eligibility is unchanged.
- Removed partner delivery filter, address/quote UI, delivery quote requests and courier controls in partner mode. Grocery WhatsApp checkout is unchanged. Legacy orders remain readable, with unsupported legacy actions referred to administration.
- Pickup checkout fingerprints and payloads no longer depend on a saved delivery address; duplicate-request protection remains.

## Validation

Passed tree-sitter Dart syntax parsing, relative-import resolution, Android XML parsing, launcher asset checks and source checks for pickup-only request generation. Updated checkout regression coverage for disabled pickup, delivery-only products, stale choices and idempotency across restart. Removed obsolete assertions requiring the retired courier UI.

Flutter/Dart SDK is not installed in this workspace: flutter analyze, Flutter tests, APK build, launcher masks and device visual QA have NOT been run.

## Device checks

1. Reinstall Member and Admin and inspect launcher icons with normal and themed Android icons.
2. Switch all five Member tabs; check centered header at normal and enlarged text size.
3. Check Home metric heights and Points Store balance against account data.
4. Verify pickup product checkout succeeds, delivery-only product cannot be ordered, and old delivery selection cannot add a fee.
5. Confirm weekly points history and Grocery WhatsApp order flow still work.
