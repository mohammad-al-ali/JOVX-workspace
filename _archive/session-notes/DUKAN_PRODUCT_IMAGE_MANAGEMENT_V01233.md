# Dukan Al Hara — Product Image Management v0.12.33

Version: `0.12.33+154`

## Scope
Adds complete product-image management inside Dukan Al Hara product create/edit flow without opening the store or activating inventory.

## Admin UX
- Current product image is shown in the Add/Edit Product dialog.
- Add / Change / Delete image actions are available in the same dialog.
- Native Android image picker.
- Interactive square 1:1 crop with pan, pinch and zoom slider.
- Preview before approval.
- Cropped output: 1200×1200 JPEG, quality 88, maximum 2 MiB.
- Product list shows image thumbnails when available.
- Editing product data without touching the image preserves the existing image.

## Backend / Storage
- `admin-grocery v4` deployed with JWT verification enabled.
- Image upload/delete is restricted to active JOVX `super_admin` / `admin` roles.
- Uses existing public bucket `store-products`.
- Managed object path: `grocery/dukan_al_hara/<product_id>/<unique>.jpg`.
- Unique file names avoid stale CDN cache when replacing an image.
- Old managed image is removed only after the replacement upload and DB update succeed.
- Delete can remove only the managed Dukan image path; arbitrary external URLs are never deleted from Storage.
- `grocery_products.image_url` remains the single Member-facing image field.

## Preservation / Safety
- `save_product` no longer nulls `image_url` when image data is omitted.
- Existing barcode, featured, min-stock and sort-order values are also preserved when the editor does not touch them.
- Dukan launch-readiness gate remains in place.
- Store remains closed until its existing readiness requirements are met.
- No products or inventory were activated by this release.
