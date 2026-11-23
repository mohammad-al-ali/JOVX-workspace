# JOVX Member v0.17.50 — Ads Cache Hardening RC

Base: JOVX-Member-v0.17.49-Experience-Simplification-Official.zip
Status: Release Candidate — not approved for public release.

## Changes
- Ads are cached only after resolving the current member session.
- Cache identity and epoch isolate accounts; logout and account switches clear cached decisions, carousels, impression acknowledgements, and pending requests.
- Late responses from a previous identity are discarded.
- Impression tracking marks an event acknowledged only after the server succeeds.
- Concurrent impression requests share one in-flight operation.
- Failed requests retain the same event ID for retry; the server remains authoritative for deduplication.
- A completed reward response cannot update a different member's balance after an account switch.
- Carousel caching now respects the requested number of ads.
- The original networking, business logic, backend, and production configuration are unchanged.

## Verification
Static source gates passed: all 514 baseline files accounted for, eight intended existing-file changes, no missing local imports, original JovxApi unchanged. Eleven Dart regression tests were added, but they have NOT been executed here because Flutter/Dart are unavailable. No compilation, APK build, or device test is claimed.

## Release gate
Run RUN_ADS_CACHE_REGRESSION_WINDOWS.ps1 with Flutter 3.47.0+.
The script resolves dependencies, checks formatting, analyzes the application, executes the new regression tests and the complete test suite. Use -ReleaseBuild for the existing Android release gate. Resolve and retain pubspec.lock after dependency resolution. Signing credentials must remain outside this archive.

Do not overwrite the approved v0.17.49 source or publish this RC until the full gates pass. No production deployment or database change is included.
