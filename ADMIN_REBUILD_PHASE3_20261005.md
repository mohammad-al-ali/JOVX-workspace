# Admin rebuild — phase 3: Store management

The owner authorized إدارة المتجر after completing Membership management. This phase is complete; pause before Rewards until the owner confirms. The final Android Studio source ZIP remains due after all five phases.

## Delivered

- Renamed the main destination إدارة المتجر and replaced the old summary/shortcut layer with three direct, capability-filtered sections: Partners, Points Store, and Grocery. Toolbar sync refreshes the visible section. Only the selected workspace mounts and requests data.
- Partners opens the searchable directory directly. Add partner honors the server's creation permission. Visible status chips include pending approval; category, city and sort stay in optional filters. Cards focus on name, category, discount and status, while the existing detail/editor/branch/offer/staff flows remain accessible. Removed the duplicated status dropdown and summary counts from the list. Debounced searches immediately invalidate old requests, and load failures offer retry rather than a false empty result.
- Points Store separates Products, Product review and Inventory into independently loaded views. Opening products no longer waits for review or inventory requests; concurrent refreshes of the same scope serialize. Existing product ownership and price units are preserved. Primary creation opens a points product; a secondary action retains cash product creation. Internal products open their editor and partner products open review.
- Shared catalog search handles Arabic alif variants, diacritics and Arabic/Persian digits. Product status and category filters include a clear/reset action. These filters operate on the current endpoint response; endpoint limits are unchanged.
- Grocery management shows Products/categories and Inventory/register, with store opening/closing and settings. Order processing stays in Home. Legacy grocery routes retain their existing three-section navigation for compatibility. Grocery catalog and overview reads run together; catalog snapshots stay separate by view and older overview responses cannot replace newer ones. Failed management loads disable write controls until a successful retry. This workspace does not start the order polling timer.
- Grocery receiving, adjustments, waste/returns, receipt correction, prices and product editors retain their existing behavior. Saturday–Friday records in Syria time remain available in the stock register. No suppliers or separate delivery management were added.
- Fixed stock editing that previously converted invalid input into zero. The dialog accepts nonnegative whole quantities, supports Arabic digits, preserves server errors and entered values, and blocks duplicate saves. It clearly states the entered amount is the total stock, not an added quantity. Partner inventory remains managed by the partner.
- Original logo asset, theme colors and fonts are unchanged. Larger accessibility text uses two lines for the longer bottom navigation names.

## Validation

- All 138 permanent Flutter tests passed in the full run. The temporary visual test initially needed its navigation finder updated after the intentional multiline label change; its final standalone rerun passed.
- Ten phase 3 tests cover lazy loading and sync routing, role restrictions, stale partner search responses, error retries, catalog search/reset, price units and editor ownership, stock validation/server errors/duplicate prevention, grocery state changes and disposal during a read.
- Strict Flutter analysis: no issues. Git whitespace check passed.
- Rendered and inspected actual Flutter RTL screens at 390×900 and 320×850 with 1.6 text scale, including all three workspaces and inventory. Preview data are synthetic.
- No backend change/deployment, live catalog or stock mutations, Member edits, release, cloud build, APK/device test or final ZIP in this phase. Existing server pagination/payload limits remain unchanged; no numerical speed improvement is claimed.

## Next phases — require owner confirmation

4. المكافآت
5. السجلات, final five-tab integration, then the Android Studio source ZIP and device testing.
