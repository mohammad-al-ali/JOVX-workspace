# Member review — 1 October 2026

## Changes
- Removed the Home active-order strip and its order loading/listeners. Order history remains accessible from Store.
- Home uses the member's selected avatar with authenticated image headers and updates when the avatar URL changes.
- Notifications occupy the same trailing header slot on Home, Partners, Store, Card, and Watch & Earn. Partners has a filter action in the opposite slot; favorites and open-now filters now actually affect results.
- Grocery banner retains the approved background, adds its storefront icon and native IBM copy: «خير الحارة… لَمّة البيت» / «كل يوم طازج، وكل احتياجاتك بطلب واحد».
- Product cards and product detail use «توفير».
- Grocery and Points Store retain a five-minute, account-and-login-epoch-scoped display snapshot. Reopening paints it immediately while refreshing. Concurrent loads share one request, with a 20-second timeout. Failed refreshes retain the display but block transactions until fresh validation. No cached balance is applied as authoritative.
- Grocery filters are computed once per build, rather than once per product tile.

## Reward failure confirmed and repaired on the configured backend
Project: mxtyrcxofcswcrfcjvaf. No change to the independent Kawalees project.
The 1 October server log reported JOVX_REWARDED_POINTS_NOT_ISSUED. A 43-second creative had 41 seconds of accepted progress, satisfying the 40-second threshold. The old completion routine omitted economy_version=2 and wrote public points directly into the internal ledger; the promotional gate silently rejected the insert.

The narrow SQL patch in backend/patches/rewarded_ads_economy_v2_20261001.sql was applied:
- Approved local rewarded campaigns can credit only a matching verified view with eligible time, sufficient progress, matching actor, exact reward amount, and unique external ID.
- Public reward points are converted to ten internal ledger units per point; the existing balance view already returns public points.
- Global economy enablement remains respected. Unrelated promotional_points_enabled remains false.
- Existing service-only EXECUTE grants and empty search_path were retained.
- The client rejects incomplete success payloads instead of displaying a false zero-point success.

## Verification and limits
- On-server transaction tests passed before and after deployment: one award, idempotent retry with unchanged balance, and rejection of incomplete viewing. All test awards were rolled back; no user balance was manually credited.
- Verified the incomplete user view remained uncompleted after testing, and unrelated promotion switches and function grants remained unchanged.
- Dart grammar validation passed for modified sources/tests. Added account-isolation and request-coalescing regression tests; updated the legacy Home assertion for removal of the order strip.
- Flutter/Dart SDK is unavailable in this workspace: Flutter analyze, Flutter tests, APK compilation, rendered device layout and measured phone startup timings have NOT been verified here.
- Warm navigation should improve; first cold entry still requires server access. This is not a claim of measured end-to-end latency elimination.
- Security advisor output includes unrelated existing view/function notices; no table policies, views or grants were broadened. See https://supabase.com/docs/guides/database/database-linter .

## Device acceptance
1. Confirm Home avatar matches Profile, including after replacing it.
2. Visit all five tabs: notification position is consistent; Partners filter is visible and affects results.
3. Open Grocery/Points twice; second visit paints existing content while refreshing. Retry after offline refresh; purchases must remain blocked until current data arrives.
4. Watch the full video and check the increase in points and one ledger entry. Reopening/retrying must not credit twice.
