# JOVX Member v0.17.7 — Performance Hardening

Version: `0.17.7+1707`

## Goal
Preserve the Member app's existing cache/progressive-loading architecture while removing server work and controller rebuilds that the Home screen does not need.

## Client changes
- Home bootstrap now requests `lite=1`.
- Silent member refresh no longer publishes an extra controller-wide notification just to set the internal `memberRefreshing` flag. Fresh/retained data still publishes normally when the refresh finishes.
- Existing Member performance foundations are preserved: session RAM cache, shared HTTP connections, disk/memory image cache, progressive startup, catalog SWR window, and lazy page construction.

## Backend deployed
- `member-home-bootstrap` v3 — SHA256 `8dcd187e0210692c1eea03689b6235d9c0489f9da332e6635d06a59dfd9bd72b`
  - New `lite=1` mode reads the member summary plus Daily Reward state required by Home.
  - It does not additionally fetch notification unread data, points settings/balance, missions, and mission progress that the current Home repository does not consume.
  - Full v2-compatible behavior remains available when `lite=1` is absent, preserving older app compatibility.

## QA completed
- Changed Dart files passed structural delimiter scanning.
- Relative Dart imports resolved successfully.
- Member package ID remains `com.jovx.app`.
- Edge v3 source passed static TypeScript syntax validation before release packaging.

## Important caveat
No Flutter Android build, real-device startup timing, image decode benchmark, or Profile Mode frame analysis has been performed here. No fabricated milliseconds or percentage improvement is claimed.

## Region decision
The database remains in `ap-northeast-2` (Seoul). A region move is intentionally deferred until the optimized clients are measured on real devices.

## Backward compatibility
`lite=1` is opt-in. Older Member APKs without the flag keep the previous full bootstrap response.
