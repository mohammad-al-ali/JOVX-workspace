# JOVX Member v0.16.74 — Image Cache V2 RC

## Scope
Third performance pass only. Built directly on v0.16.73 Shared Network Client RC.

## Changes
- Removed synchronous `existsSync()` / `lengthSync()` probes from image widget builds.
- Added one process-wide asynchronous disk-cache index (`JovxDiskImageCache.warmUp`).
- Added a pure-memory `peek()` fast path for already-known cached images.
- Startup warms the disk index after `runApp()` without blocking first frame.
- Converted `JovxCachedNetworkImage` to a stateful resolver so each widget retains its async load result instead of creating a new future on rebuild.
- Preserved concurrent-request deduplication and the dedicated shared media HTTP client.
- Preserved atomic `.part -> final` writes and Supabase image resizing fallback.
- Cache downloads/evictions/cleanup update the memory index immediately.
- Cache cleanup remains asynchronous and bounded to 160 MB.
- Interrupted `.part` files and tiny invalid cache files are removed asynchronously during warm-up.

## Explicitly not changed
- Home data SWR strategy.
- Store bootstrap ordering.
- Local font packaging.
- Widget rebuild audit.
- Remaining direct `Image.network` call sites outside the partner/store cached-image path.

## Expected effect
- No file-system stat/existence calls from partner/store image builds.
- Less UI-thread jank while opening or scrolling partner/store grids.
- Cached images still survive app restarts and are discovered asynchronously once per process.
