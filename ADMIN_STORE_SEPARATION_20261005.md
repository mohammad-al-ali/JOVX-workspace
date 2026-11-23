# Store responsibility separation — Admin 0.12.63+184

MN2 prioritizes points-store orders, products and inventory. SH3 prioritizes general-store orders, products, inventory and partners. Every existing staff capability is preserved; focus controls presentation, not authorization.

## Changes

- Home has independent Points Store and General Store queues, filters, snapshots and pagination. The responsible account selects its own queue first. Shortcuts carry an explicit store_section to the destination screen.
- Commerce has separate Partners, General Store, Points Store and Grocery sections. General-store/partner emphasis never highlights the points section.
- Points catalog exposes only points-product creation and stock. Partner product review stays in the general-store section. General catalog exposes cash-product creation.
- Server reads filter products using specs.reward_only and orders using payment_method before pagination. Missing or false reward_only stays in the general store, preserving legacy products. The default all scope supports older clients and generic notification links.
- Catalog reads skip the unrelated order snapshot. Inventory includes product classification, fetches all pages and reports errors instead of displaying a false empty list.
- Existing order lifecycle, accounting, stock identities, permissions and archive filtering are retained. No data deletion, schema migration, balance change or stock write was performed in this release.
- The four banner concepts were revised in the conversation to distinguish MN2 from SH3. They remain design previews for Member; this Admin package does not claim to implement a Member banner.

## Validation

- 175 Flutter tests validated, including separate home snapshots and older-page requests, section-specific catalog/create/inventory behavior, cross-section access, shortcut routing and 320px layout at 1.6 text scale. The full run passed 174 with one stale version assertion; that assertion was updated and its three-test suite passed on the final source.
- Flutter analysis: no issues.
- 12 backend tests passed, including both scopes, legacy/null product classification, paging beyond 150 records, archived-order exclusion, existing authorization and read-error propagation.
- Authenticated live checks passed for MN2 and SH3: four points products and four general products, matching inventory IDs for each scope, zero points orders and one general order. Both accounts could deliberately access both scopes, and archived owner orders remained excluded.
- No APK was built or installed here. Build in Android Studio using the included instructions.

## Deployment

Supabase project mxtyrcxofcswcrfcjvaf: admin-orders v11, admin-store v8, admin-inventory v4. Existing POST mutations and staff checks remain unchanged. No manual SQL is required.
