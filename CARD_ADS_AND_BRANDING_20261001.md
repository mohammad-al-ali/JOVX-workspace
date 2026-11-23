# Member launcher, Grocery banner, Card and Rewarded Ads — 2026-10-01

## Changes
- Member launcher monogram reduced to roughly 54% art height, with Admin-matched emerald/forest gradient and gold. Existing adaptive inset and monochrome resources remain. In-app marks and Admin launcher are unchanged.
- Grocery hero uses a companion 2:1 shopping-bag illustration and native IBM copy: دكان الحارة / اجمع احتياجاتك في طلب واحد / خبز، خضار وأساسيات البيت. Same shape, text area and responsive minimum size as Points Store; no delivery tracking claims.
- Card QR relative expiry is anchored to receipt time when expires_at is missing/invalid. Expired server deadlines remain expired. QR and family requests discard stale-account results, use the controller session store, and stop publishing after disposal. Missing member data now has a recoverable error state instead of a permanent skeleton.
- Rewarded Ads list discards stale responses and prevents multiple video routes. Video initialization/start are bounded; playback pauses in background; disposed/account-changed views cannot grant points to a new account.
- Completion waits for the final progress heartbeat and retains the same view ID for retry. Errors expose an explicit retry button; failed completion releases the loading/back lock. Already-rewarded responses do not claim a new award. The hero wraps balance text at large sizes.

## Validation
Dart syntax and relative imports passed. Added relative-expiry and expired-deadline regression cases to card_real_qr_test.dart. Updated an obsolete source assertion for refreshMember.
Flutter/Dart SDK unavailable: analyzer, widget tests, video playback, APK build and device QA NOT run.

Device checks: launcher spacing with round/squircle masks; Grocery hero at large font sizes; QR expiration and refresh; switch accounts while Card loads; background/resume a video; disconnect at completion and retry, confirming only one award.

## Assets and generation
Built-in image generation used. Installed launcher raster: android/app/src/main/res/drawable-nodpi/jovx_launcher_art.webp plus density launcher PNGs. Banner: assets/visual_identity/dukan_points_style_20261001.webp.
Icon prompt: preserve exact Member gold monogram, center at 54% height with safe margins, match Admin forest-green/emerald gradient and gold, no frame or text.
Banner prompt: companion to Points Store in the same premium 3D forest-green/mint ribbon style; grocery bag with bread, milk and vegetables on the left; right 60% dark negative space; no text, coins or stars. Arabic copy is rendered by Flutter using bundled IBM.
