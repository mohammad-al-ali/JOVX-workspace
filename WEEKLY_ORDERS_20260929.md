# Weekly member order history

- Store and Dukan history default to Monday–Sunday in Syria time; previous/next week controls remain visible even for empty weeks.
- Server filters BEFORE payload hydration, with 50-row pages within each week. Older unfinished orders remain in the current view. Records are not deleted.
- Store history is screen-local: browsing old weeks cannot overwrite Home's active order snapshot.
- Removed 15/20-second history polling; refresh on pull and application resume. Guard responses by account/request generation.
- Member no longer fetches courier snapshots, exposes courier tracking/maps/codes, or shows vehicle icons in orders, checkout, profile and notifications. Partner checkout/address/fees and WhatsApp grocery coordination remain supported. In-branch pickup code retained.
- Backend: new authenticated, ownership-checked member_store_orders_weekly_v1 RPC; admin-grocery-orders version 13 keeps JWT validation and existing member user_id filter. Optional week_offset preserves older-client behavior.

## Verification

- Live SQL: compared weekly payloads for existing Store owners across four weeks, tested empty pagination and missing-auth rejection. Anon cannot execute the new RPC.
- Node: backend_tests/weekly_history_edge_test.mjs passed boundary, ownership filter, pagination, invalid input and legacy compatibility checks using the actual deployed handler's query-building block with a mocked query client.
- Edge source readback matched deployed version 13. This is not an end-to-end authenticated mobile test.
- Security advisor flags authenticated SECURITY DEFINER exposure for the new RPC; it is an intentional member API with auth.uid ownership predicate and fixed empty search_path. No table permissions were broadened.
- Flutter/Dart SDK unavailable here: app build and device UI verification remain pending.

## Phone check

Open My Orders: both tabs show current week; previous/next changes the requested week, including empty weeks. Pull to refresh. Check older unfinished orders remain visible in current week. Check no courier map, live ETA, assignment or courier proof code. Return Home and confirm active order unchanged. Verify cancellation refreshes the selected week.

