# JOVX v0.16.71 — Persistent Cache + SWR Performance Pass

## Scope
This RC targets the reported cold/reopen slowness in Partners and Store, especially repeated image and catalog loading.

## Implemented
- Persistent on-device disk cache for partner/store network images without adding a new package dependency.
- Stable URL/version-based cache keys: a cached image is reused across app launches and only a changed URL/version creates a new cache entry.
- Supabase public-image resize delivery is attempted for card-sized images, with automatic fallback to the original object URL.
- Canonical image tiers (720px cards / 1080px detail) avoid downloading the same source at many near-identical sizes.
- Image decode sizing is kept close to actual display size to reduce RAM and decode work.
- Disk image cache is bounded (~160 MB) with cleanup of older cached files when needed.
- Store catalog is now persisted locally for up to 30 days.
- Store startup follows stale-while-revalidate: show saved products immediately, refresh silently in the background when stale, and update the UI only if catalog content changed.
- Partner catalog stale retention extended to 30 days while the controller still refreshes stale data in the background.
- Store network refresh requests are deduplicated; catalog persistence is non-blocking.
- Partners and Store product grids were converted from nested shrink-wrapped grids to sliver grids so off-screen cards/images are created lazily while scrolling.
- Partner cover images in Home, Partners, Partner Details, Offers, and store product cards/details now use the persistent image cache path.
- Fixed a duplicate local declaration in the Partners map method found during the pass.

## Expected behavior
1. First visit: visible images may download once.
2. Reopen app: previously seen partner/store images should render from disk instead of visibly downloading again.
3. Reopen Store: saved catalog should appear immediately; background refresh should not blank the page.
4. Scroll: later images should start loading as their cards approach the viewport rather than all at once.
5. Pull-to-refresh: forces latest catalog data while keeping current content visible.
6. Offline/weak network: last saved partners/store data and cached images remain usable (within retention / until OS clears cache files).

## Validation status
- Source-level checks completed in the artifact environment.
- Flutter SDK is not installed in the artifact environment, so `flutter analyze` / APK build must be run on the normal JOVX build machine before promoting this RC to Official.
