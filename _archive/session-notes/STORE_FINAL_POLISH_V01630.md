# JOVX Member v0.16.30 — Store Final Polish RC

Base: JOVX-Flutter-v0.16.29-Store-Flow-Polish-RC

## Changes
- Product images can honor an internal `_image_quarter_turns` metadata hint so incorrectly oriented uploads render upright without hardcoding product IDs.
- The temporary QA latte products now carry the rotation hint needed for their current source image.
- Internal/test product specs are hidden from the member UI (`qa_case`, test/source/import metadata, private `_...` keys, etc.).
- Common customer-facing product spec keys are translated to Arabic labels and common values are localized.
- If no customer-facing specs remain, the `المواصفات` section is hidden entirely.
- Empty checkout state now uses the title `السلة` and is positioned higher to reduce excess dead space.
- Shared store product thumbnails also honor the same rotation metadata.

## Scope
- No checkout, pricing, inventory, order-state, savings, or points logic changed.
- Backend change is limited to adding the private image-rotation metadata field to the three temporary QA products.

## Validation
- Targeted source inspection and structural checks completed.
- Flutter SDK is unavailable in the working environment, so device build/analyze/test is still required before Official promotion.
