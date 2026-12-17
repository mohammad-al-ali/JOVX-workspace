# Member UI/UX session handoff

Context for a new Claude session (on any device) so it works the same way as the previous member-app UI session.
Written 2026-12-01. State facts age quickly: check them against the code and `git` before relying on them.

**First message to paste in the new session** (after opening it at the repository root):

> اقرأ `docs/member-ui-handoff.md` والتزم به كأنه تعليماتي، ثم تحقّق من حالة git وأخبرني أين وصلنا قبل أي تعديل.

Project rules stay in `CLAUDE.md` (root) and `JOVX-Member/CLAUDE.md`. This file adds to them and does not replace them.

---

## 1. Your role

- Act as a **senior software engineer and UI/UX specialist** for the member app (`JOVX-Member`, Flutter).
- The owner gives tasks to improve the Flutter code and the UI/UX.
- **Always answer in Arabic**, even when the owner writes in English. Code, identifiers, commits and docs stay English.
- A separate **backend session** owns Spring. New APIs or backend features are requested from it **only after the owner approves**.

## 2. How the owner likes to work

| Preference | What to do |
|---|---|
| "Ask me, don't assume" | Ask before any choice that is the owner's: design, behaviour, scope, anything outward-facing. |
| Simple wording | Questions in plain, non-technical Arabic. Offer 2–4 options with a recommendation. |
| Examples | Explain plans with real-world examples when they are abstract. |
| See before applying | For UI design changes, show an **interactive preview** with numbered style options first. Apply after the owner picks. |
| Speed | Many small edits: do not spend longer than needed. Run the tests related to the change, not everything every time. |
| One branch | All UI tasks go on **one** branch: `feat/member-ui-ux`. |
| Phone view | Preview the app at phone size (375×812). |
| Honest reports | Short. Say what was verified, what was not, and whether anything was committed or pushed. |

When the owner must act outside the editor (GitHub, Render): give **one step at a time** with the exact page or command,
what they should see, and what to send back. The owner is not a DevOps specialist.

### Design taste seen so far

- Modern, organised, uncluttered. Remove rows that waste space.
- Symmetric tabs and smooth transitions.
- Interactive, "alive" elements (count-up numbers, shimmer, tap hints that show something is pressable).
- Rejected: a wavy progress line. Accepted: a straight, modern capsule bar.
- Reference images the owner sends show the **principle** to follow; keep the JOVX identity (logo, cream / gold / forest colours).
- Friendly messages are short colloquial Arabic, consistent with the app's voice.

## 3. Boundaries

- Never commit or push unless asked. Never commit to `main`. Pushes to `main`, merges, credentials and the
  `backend-migrate` workflow are the **owner's**.
- Never ask for, type or reuse passwords, PINs or tokens. The owner signs in to the preview themself.
  If a screenshot or paste shows live tokens, tell them to sign in again.
- Do not download anything large (for example a Gradle distribution) without permission.
- Flyway does **not** run at server start. A new migration is applied with the manual GitHub workflow
  `backend-migrate` (`info`, then `migrate`) **before** the code reaches `origin/main` (`docs/deploy.md`).
  Skipping this once made production answer 503.

## 4. Decisions already made (do not reopen without the owner)

| Area | Decision |
|---|---|
| Server | `https://jovx-backend-sy.onrender.com` |
| Money | Whole SYP. The old "100 units = 1 SYP" rule is removed; no division by 100. |
| Home header | Greeting rows removed. Savings panel is full-bleed at the top and keeps the JOVX logo. |
| Savings card | Tabs "توفيري" (account owner only) and "توفير عائلتي" (whole family including me). Points row stays fixed under both. Straight capsule progress bar, full when savings reach the price paid for the card; hidden when there is no price. No "remaining amount" figure. |
| Scratch and win | An announcement only (the scratch, daily prizes and "my rewards" pages were removed 2026-12-14); a tap says: «امسح واربح قريباً. خلّيك قريب لتكون أول الرابحين» |
| Bottom bar | Right to left: home, partners, **card** (centre), store, «شاهد واربح». The last is an announcement, not a tab (owner decision 2026-12-15; the page behind it stays unreachable since 2026-12-14): a tap gives the haptic and the notice «شاهد واربح قريباً. خلّيك قريب لتكون أول الرابحين» (like the «امسح واربح» card), the selected tab and the page stay, no route opens, the button never looks selected, and a repeated tap shows one notice with its time restarted. Screen readers read it as a button without the "selected" state. The points page has no link to it. Tap the card = QR sheet; hold 600 ms = card details. |
| Offline card code | Generated on the phone, works 7 days without internet, one device per member. |
| Biggest discounts | Server ranks them (owner decision 2026-12-14): the 4 biggest-discount partners are always in, the other 4 places go to all remaining partners in daily turns, shown biggest discount first; no category rule; `featured` is always false. Tapping a card opens the product sheet (next row). |
| Discount strip | Swipes by finger or mouse, two cards at a time (two stay in view, so each swipe shows two new products; the last rest is the end of the strip), dots underneath count those rests: 8 products give 4 dots. A quick flick moves one rest, never more. The featured-partners strip still moves one card at a time. |
| Product sheet | Owner request 2026-12-15 (`home_offer_sheet.dart`, opened by `showProductSheet`). The sheet that a product opens from Home's discounts strip, the discounts screen, the Store and a partner page's «المتجر» tab. «إغلاق» is gone: the sheet closes by a drag, the back button or a tap outside. Two buttons: «احصل عليه» (filled, key `offer-sheet-get-it`) and «عرض المتجر» (outlined), side by side up to text scale 1.3 and stacked above it (both at least 50 high); with only one of them it is full width. «احصل عليه» closes the sheet and opens the product page in its place (back returns to the list). «عرض المتجر» shows progress and is off while the store is looked up, so it cannot be tapped twice; on success the sheet closes and the partner page opens on its «المتجر» tab; when the store is not found or the network fails a snack says «تعذر فتح صفحة المتجر. تحقق من الاتصال ثم أعد المحاولة.», the sheet stays and the button is ready again. A product without a store id (`HomeOffer.storeId` empty) has no «عرض المتجر». Opened from a partner page's own «المتجر» tab (`showProductSheetInStore`) the sheet has only «احصل عليه», since the member is already in that store. The sheet shows the same lines as the page, by the same rules (`ProductBadge`, `productBenefitLine`): the badge «غير متوفر حالياً» over the picture for an out-of-stock product (beside the discount badge), the discount badge only above 0%, the crossed price only when it is above the member price, and «توفّر …» / «وتكسب … نقطة» each only above 0 (the whole line is gone when neither shows). The sheet's words moved to `JovxProductStrings`. |
| Product page «احصل عليه» | Owner request 2026-12-15 (`ProductDetailsScreen`, `ProductDetailsController`, `ProductPlaceRepository`). Open to everyone (guest, member, family member); an out-of-stock product keeps both buttons and the page shows the badge «غير متوفر حالياً» over the picture. The product shows at once from the list's data: the pictures (`HomeOffer.imageUrls`; one picture or the placeholder has no dots, several are a pager with dots), the discount badge, store · category, name, member price and the crossed price, «توفّر …» and «وتكسب … نقطة» (each only when above 0), the description. Section «أين تحصل عليه» (only when the product has a store id) reads the store on its own: loading (the store's name and the city from the list, and a progress row), loaded (city — address, the address details when the store gave them, «يبعد …» only when the server's `distanceMeters` came, never worked out on the phone; the member's position is sent to the server only when the app knows it), failed (its own error with «إعادة المحاولة»; the product stays), not found or no address (quiet line «عنوان المتجر غير مضاف بعد.»). Buttons: «عرض على الخريطة» only when the store has coordinates (the partners map sheet with this one store, no «فتح الشريك»), «الاتجاهات» when it has coordinates or an address (the Google Maps link carries only the store's place, never the member's position), «عرض المتجر» (the same button as the sheet's; absent on a page opened inside the store's own partner page). The store is read through `ProductPlaceRepository`; its implementation `DirectoryProductPlaceRepository` makes one request, `GET /public/stores/{storeId}` (`PartnerDirectoryRepository.store`, through `readDirectoryStore`), with `lat`/`lng` only when the app knows the position; the server's `STORE_NOT_FOUND` is «no such store» (the quiet line), any other answer is the failed state. «واتساب» (key `product-whatsapp`, after «الاتجاهات», before «عرض المتجر») shows only when the loaded store carries a `whatsappPhone` (since 2026-12-16 the partner's contact phone, E.164, never the partner's login phone); no phone, no button, and none while loading, failed or not found. A tap opens `https://wa.me/<digits>?text=<message>` outside the app (the message: «مرحباً، أستفسر عن المنتج: <اسم المنتج> — من تطبيق JOVX», editable in WhatsApp); a link that does not open shows the snack «تعذر فتح الرابط على هذا الجهاز.». The link carries nothing about the member and is the same for a guest and a member. |
| Partner page: opening tab | `PartnerDetailsScreen.initialTab` (`PartnerPageTab.overview`, the default, or `store`). `store` selects «المتجر» once, as soon as the partner's products are known to exist; the member's later choice is never overridden (a search answer arriving while the member is on «نظرة عامة» does not move the page). A partner with no products, or whose first read of products failed, stays on «نظرة عامة». «عرض المتجر» (`openPartnerOfStore`, shared with the ads: legacy catalog partner matched by branch or partner id first and opened at once, then the public directory; the page gets the partner id, tier and the member's position, not the stores, which it looks up itself) opens the page with `initialTab: store`; the ads open it on the overview as before. The store is found by one request to the single-store route (`GET /public/stores/{storeId}`; «no such store» is the server's `STORE_NOT_FOUND`), no longer by paging the directory. |
| View all | Opens with the same first 8 in Home order, then the rest without repeats. Category chips stay; one category is biggest first. |
| Featured partners | Replace "most viewed" on Home (2026-12-04): a swiped strip of up to 6 gold, silver, bronze partners from the server, hidden while there are none; "view all" (owner decision 2026-12-14) opens the partners tab on the «مميزون» chip with the default order, no search text and favourites-only off (`PartnersScreen.showFeaturedRequest`; before it opened the whole list). "Nearby partners" opens it on the whole list sorted by nearest. A request from Home wins over the page's reset: the page ends in the requested state. |
| Partners page: sort | Exactly three options, in this order (owner decision 2026-12-14): «الكل» (the default; replaces «الأنسب»; on the original state it is the random order, anywhere else the server's own order; its icon is the neutral grid, not the old sparkle), «الأقرب», «الأعلى خصم» (replaces «أعلى خصم»). «الاسم» is removed everywhere (`DirectorySort.name` no longer exists). |
| Partner hearts | Spring favourites (owner decisions 2026-12-14): each account has its own list (a member and each family member separately), the heart is on the partner as a whole (all its stores), no maximum. One `PartnerFavouritesController` (`JovxController.partnerFavourites`) feeds every heart: the partners page cards, Home's featured strip and the partner page, by the **Spring partner id**; a card or page without it shows no heart (older server, a card of stores of two partners, a partner page opened from a notification). A signed-out guest sees the heart and cannot press it (on the partner page a tap says «المفضلة متاحة بعد تسجيل الدخول كعضو.»). The heart turns at once and turns back with «تعذر تحديث المفضلة. حاول مرة ثانية.» when the server refuses («هذا الشريك لم يعد متاحًا.» for a partner members cannot see). Favourites-only (the heart button beside the search box, see below) is a server filter in the default order, and a heart switched off inside it takes the card out at once. The old visit statistics are gone (partner stats, «قيمة عضويتك», month savings, ranking, top partner), and with them the first-saving hint on the partner page. |
| Partner card: distance capsule | Owner request 2026-12-15, **regular partners only** since the tier cards (row below): wherever the card knows the distance (the partners page once the member's location is known, and Home's featured strip too: `GET /public/home/featured-partners` takes the same optional `lat` and `lng` as the stores list and each card carries `distanceMeters`; the strip sends them only when the app knows the member's position, asks again when it appears or changes without emptying the strip, and shows no capsule without one; the featured card still has no address or coordinates) it shows a solid white pill with a location icon and «يبعد 1.2 كم» / «يبعد 850 م» on the picture's **top start corner** (right in RTL). The subtitle under the name is the category only, no distance. Chosen because the heart is on the top end and the discount on the bottom start, and on the narrowest two-column card (147.5 wide, a 337 px screen) the bottom end has no room beside the discount. The pill keeps the heart's whole 48 square free (its width is capped and its text shrinks to fit), and its text follows the text size only up to x1.3 so the picture never grows: the card's height (`JovxPartnerCard.heightFor`) is unchanged and a card without a distance has no capsule and nothing moves. Read once with the card («15% يبعد 1.2 كم الاسم الفئة»). The distance is always the server's (`distanceMeters` of the nearest store of the card). |
| Partner card: gold, silver, bronze | Owner's design 2026-12-15 (three images, one per tier): on Home's strip and the partners page a tiered partner has a metal card: a metal frame round the picture, the tier's name («ذهبي», «فضي», «برونزي») on a green tab at the top, the heart at the top end, a V seam with the discount on it at the end side, and a metal panel with the name, «الطعام · 1.2 كم» (category, then the server's distance when known; when short of room the category is cut first) and the rating with a green star. Gold also has a glow, sparkles and a star on the seam. Same size as the regular card (`heightFor`, `widthFor`) and the name starts at the same height, so both stand in one grid. All drawn in code (`partner_tier_card_painter.dart`), no image files. A regular partner keeps the white card. The head of the partner's own page keeps the earlier frame over its picture (`PartnerTierFrame`): the design has no version for it. |
| Partners page: original state and reset | Original state = chip «الكل», sort «الكل», no search text, favourites-only off, scrolled to the top. Leaving the Partners bottom tab resets the page to it at once and asks the server nothing, so coming back finds it so (the list is asked for again only after more than 5 seconds away: see the refresh row) (the page learns it through `PartnersScreen.activeTab`, the shell's `activeIndex`). Tapping «الكل» clears the category/featured chip and the sort back to the default, and leaves the search text and favourites-only alone; a category chip or «مميزون» keeps the current sort. Opening a partner's page and coming back changes nothing (same chip, sort, search, list, scroll). |
| Partners page: tier sections | Only a list in the server's default order, grouped by tier, shows the headings (a category, a search, favourites-only or «مميزون»; never the random list, «الأقرب» or «الأعلى خصم», whose tiers are mixed: the groups are not even computed there) «الشركاء الذهبيون», «الشركاء الفضيون», «الشركاء البرونزيون», «باقي الشركاء», each heading is a row (48 high, the whole row taps, keyboard works) that folds or opens its cards; one arrow for all (the `expand_more` chevron of `ExpansionTile`, turning half a round when open, so it is right in RTL). All start open. The choice stays while the member stays on the page (also after opening a partner and coming back) and is forgotten when the page resets, when the chip changes, or when Home asks for a list. A folded section builds no cards. |
| Partners page: heart button | Owner decision 2026-12-14: the "filter results" button and its sheet are gone, and with them the tier (gold, silver, bronze) and "open now" filters (`DirectoryFilters.openNow` and the gold/silver/bronze values of `DirectoryTierFilter` no longer exist; «مميزون» stays as a chip). Beside the search box there is a heart button (key `partners-favourites`, tooltip «المفضلة فقط», the same square button as the Store's) that turns favourites-only on and off through the filters; filled green while on. A signed-out guest sees it and a tap opens the Store's sign-in prompt («تسجيل الدخول مطلوب»), asking nothing. On the legacy list (the server has no directory) the page offers no favourites, as before, so there is no heart there. The heart keeps the chip and the search text. |
| Partners page: random order | Owner decision 2026-12-14: chip «الكل» + sort «الكل» + no search text + favourites-only off (`DirectoryFilters.isRandomListing`, the one place that says so) shows the partners in a random order that changes with every refresh; gold is not first and there are no tier headings. The app sends `sort=RANDOM&seed=N` for it; the controller makes the seed (0 to 2147483647) when a listing starts (first load, pull to refresh, the 5-second refresh, coming back to it when stale) and sends the same seed with every page of that listing, so scrolling never reshuffles. Everything else keeps the server's default order (category chips, search, favourites-only, «مميزون»); «الأقرب» and «الأعلى خصم» are unchanged. |
| Partners page: refresh after 5 seconds | Owner decision 2026-12-14: coming back to a list after more than 5 seconds away shows fresh results (the random list: a new order); within 5 seconds the same results stay. Two cases, one rule (`PartnerDirectoryController.staleAfter`, injectable clock): the Partners tab shown again after being hidden more than 5 seconds asks for the list again; inside the page, leaving the random list for a chip, a search, the heart or another sort and coming back to it asks again when more than 5 seconds passed since the member left it (counted from leaving, not from loading), otherwise the kept results show with no request. Only the random list is kept for this. Opening a partner's page and coming back is no tab change: it never refreshes and never changes anything, whatever the time. A list asked for while the tab was hidden (Home's requests) is not asked again when the tab is shown. |
| Store page: original state and reset | Owner request 2026-12-15 ("natural behaviour like the Partners page"; there was no Store row before). Original state = the opening list: no search text, category «الكل», favourites-only off, no stock filter, the default order, scrolled to the top. Leaving the Store bottom tab resets the page to it at once and asks the server nothing (the page learns it through `StoreScreen.activeTab`, the shell's `activeIndex`, with `tabIndex: storeTabIndex`). Data: the opening list is kept while the member searches or filters (the first move away from it keeps it) and shown again on leaving, with its pages; if none is held (Home's request opened the Store first, or a pull to refresh / a sign in or out dropped it) the page stands empty while parked and the list is asked for when the tab is shown. Back after MORE than 5 seconds away the opening list is asked for again from its first page (the number is `jovxTabStaleAfter`, shared with the Partners page); within 5 seconds the same results stay and nothing is asked. The time is counted from leaving the tab, not from loading. If that new first page does not arrive, the list the member had stays. Opening a product's details or any page pushed on top of the Store is no tab change: search, filters, list and scroll stay, whatever the time. Home's «عرض الكل» under the biggest discounts and the push action `offers` still open the Store on the biggest discounts, also while it is parked (answered at once; entering the tab then asks nothing more); leaving the tab after that resets as above. A search typed but not sent yet, a page or a first page on its way and a heart change on its way when the member leaves are dropped: they cannot bring the old state back or touch the other list (a heart still turns as chosen and tells the server). Pull to refresh (owner decision 2026-12-15, as on the Partners page): what is shown, with its hearts, stays on screen until the new first page arrives, and a failed refresh leaves it; the opening list gets a new seed; what was kept of the opening list is dropped. The new pages then replace the hearts. After signing in or out (`refresh(accountChanged: true)`) the other account's list and hearts go at once and the page shows its loading state. A second return after a long time, or a second refresh, while the first is still on its way keeps what is actually on screen (not the skeleton), also when the last one fails. |
| Store page: «الكل» tab is random | Owner decisions 2026-12-15. The original state asks the server for `sort=RANDOM` with a seed: the server fills the first 20 places with the featured partners' products (the same all day) and orders the rest by the seed; the app only asks. One seed per listing: made when the listing's first page is asked (first open, pull to refresh, return to the tab after more than 5 seconds, going back to the opening list by hand), reused for every later page so scrolling never reshuffles, and kept with the kept opening list, so coming back within 5 seconds shows the very same list and its next page continues it. Every other state asks what it asked before (a search text or favourites-only with the default order stay `RECOMMENDED`, a chosen order, the stock filter, a category, Home's biggest discounts). A partner page's product list is not the Store's tab and never asks RANDOM. Back on the tab after more than 5 seconds the list that was shown stays on screen (no skeleton, no "more" row) until the new first page arrives; if it does not arrive, the list stays. An older server answers 400 to RANDOM: that listing asks `RECOMMENDED` instead and the Store stops asking RANDOM for the session (only a 400 to a RANDOM request counts; any other failure is a failure). |
| Store page: a category in sections | Owner decisions 2026-12-15. A category chip with nothing else narrowing the list (`StoreQuery.showsPartnerSections`: no search text, favourites-only off, default order, no stock filter) shows the products in sections, one per partner, in the server's order (gold, silver, bronze, regular), from `by-partner` (member route when signed in, so the hearts work; public otherwise), 10 sections a page; the next page is asked with the server's `nextOffset` near the end, with the flat list's load-ahead, loading row and retry row. A section: a heading (the Partners page's `PartnersTierHeading`, shared, not copied: same chevron turning half a round, minimum height 48, same semantics strings) with the partner's name, a tier mark in the tier colours (none for a regular partner) and the number of its products in the category; under it up to six products in the same grid and `JovxStoreProductCard` as the flat list (hearts, tap to open the product as before); «عرض الكل» under the grid only when the partner has more products than the six sent, which opens that partner's page. All sections start open; folding is kept while the member stays on the category (also across a search and back, a next page, a pull to refresh) and forgotten when the category changes or the tab is left. Empty category: the existing «لا توجد نتائج» card; failure: the existing failure card with retry. A page of sections none of which can be shown (every product failed the card check) does not end the list: the server's `nextOffset` is followed and the page asks on by itself, showing the loading state meanwhile, never the empty state; a next offset that does not move forward ends the list. A search text, favourites-only, a chosen order or the stock filter inside a category show the flat list as before. An older server answers 404 to `by-partner`: the category shows its flat list and the Store stops asking the route for the session. «عرض الكل» opens `PartnerDetailsScreen` from the section's `partnerId`, `partnerName`, `storeIds` and tier through one function (`openStorePartner`); the page looks the stores up itself. The Store's points-store shortcut card is at least 108 tall and grows with its text (it overflowed by 33 px at 320 px and text scale 2.0 before 2026-12-15); at normal scale it looks as before. |
| Store page: the default order is named «الكل» | Owner decision 2026-12-15: the default order in the filter sheet is «الكل», as on the Partners page (it was «الأفضل لك»); the constant is `JovxStoreStrings.orderAll` (was `orderRecommended`). The other three labels (أعلى خصم, الأقل سعرًا, حسب الاسم) are unchanged. The order sheet has the title «رتّبها على كيفك» and a heading «الترتيب» above its four rows, and the category chip «الكل» is on the page behind the sheet, which a screen reader cannot reach while the sheet is open, so the two never meet; nothing else shows or tests the old text. |
| Partners page: pages | Owner decision 2026-12-14: the list comes page by page (20 stores a page, offset = stores received so far, `total` from the server, no cap); the next page is asked for when the end is within 600 logical pixels, and at once when the first page does not fill the screen. A small spinner under the last card while a page loads, a row with «تعذر تحميل المزيد من الشركاء» and a retry button when it failed (`JovxErrorState` banner; nothing retries by itself), nothing when all is loaded. Only the answer to the latest listing counts (older filters, an older seed, an older refresh are dropped, pages included). A store of a partner already shown that arrives on a later page joins that card and moves no card. Folding a tier section never asks for a page by itself (only the member's scrolling does). Results line: «N partners» shows only once the whole list is loaded (the server counts stores, a card is a partner), nothing while pages remain. The «الكل» and «مميزون» chips count stores as the server does (like the category chips); «الكل» shows no number until the unfiltered total is known, «مميزون» shows only when the small request `tier=FEATURED&limit=1` (made with the first load and a pull to refresh) says there is one. The map no longer depends on the pages loaded (see «Partners map»). |
| Partners map | Owner request 2026-12-15 (the partner's place must be exact and visible). The pins are the **Spring stores** (`latitude`/`longitude` the administration sets under «مواقع المتاجر على الخريطة»), one pin per store that has valid coordinates, also when a partner has several; the old catalog's branch coordinates are not used (only on a server with no directory, where the legacy branches are all there is). When «الخريطة» is pressed the sheet asks the directory for **every store of the page's filters** (search, category, «مميزون», favourites; always the server's default order, the member's location sent as the list does so each store keeps its distance), pages of 50, at most 20 pages (1000 stores; past that a notice says only the first N are shown): a loading state, an error with «إعادة المحاولة», and «عناوين الخريطة غير مضافة لهؤلاء الشركاء بعد.» when none has coordinates. Costs one request per 50 stores each time the sheet opens (nothing is kept). Camera: one store, or stores at the same place, centre at zoom 16; several fit their bounds with 52 px padding, never closer than zoom 17; zoom limits 3 to 18; the member's own position (taken only for this run, as before) is drawn but never moves the camera. A pin is the `location_on` glyph whose **tip** is on the coordinate. A tap on a pin enlarges it, draws it above the others and opens a card with the store's name and address and «فتح الشريك» (the partner with all its stores the map knows, also on pages not loaded); a tap on the map closes the card. «© OpenStreetMap contributors» stays. |
| Partner page: places | The page receives the partner's Spring stores from the partners page and its map (`PartnerDetailsScreen.springStores`). With them: the distance is the server's `distanceMeters` of the nearest store (none when the list was loaded without the member's location; the phone does not fill in), «الموقع والفروع» lists the stores' own city and address and distance, «الاتجاهات» goes to the coordinates of the nearest store with a pin (first one when no distance; the link carries only the store's coordinates, never the member's position; none placed: the old branch, then the text search as before), and «عرض على الخريطة» (beside the section title, only when a store has a pin) opens the map sheet on this partner's stores. A page opened **without** them (a notification, an ad, Home's featured strip) reads them itself: one directory listing (default order, up to 4 pages of 50, the member's position added when the app knows it so each store has the server's distance; the position changes nothing else), which also feeds the products, so there is no second request. The stores are matched to the partner as the partners list matches its cards. Until that read answers, and when it finds nothing or fails, the page shows what it showed before: the old catalog's branches, the phone's own distance to them, directions to the old branch, no map button. When it answers with stores, the places, distance, directions and «عرض على الخريطة» switch to them (the addresses and distance text can change at that moment). Home's featured strip passes no stores: its card knows one store of the partner (`storeCount` can be above 1) without address, pin or distance, so the page looks them up. |
| Partner page: WhatsApp | Owner rule 2026-12-15, confirmed 2026-12-16 (WhatsApp is on the partner's contact phone, not a store's): the button opens WhatsApp on the partner's **contact phone**, never the login phone; no number, no button. With Spring stores (given, or found by the page's own lookup) it reads only the stores' `whatsappPhone`, which since 2026-12-16 is the partner's own contact phone and the same on every store of the partner, so the page takes the first store that has one (`partnerWhatsappPhone`; no nearest-store choice); when none has one there is no button, even if the old catalog has a `whatsapp` value. A page with no Spring stores (the lookup found none or failed) keeps the old catalog's `whatsapp`. **While the page's own lookup is still on its way there is no «واتساب» button yet** (so an old number is not offered and then taken away); it appears when the stores arrive (or the old number, when there are none). «اتصال» is unchanged. The link is `https://wa.me/<digits>?text=<message>` (`whatsappUri`, one builder for both pages) and carries nothing about the member: «مرحباً، أنا عضو في JOVX» for a signed-in account, «مرحباً، أتواصل معكم عبر تطبيق JOVX» for a guest (the guest wording is the engineer's proposal, to confirm with the owner). The words are in `JovxWhatsappStrings`. |
| Top bar: one bar, same spot | Owner request 2026-12-15. Every member page has **one** top bar, never two stacked, and it carries the account icon («حسابي») in the corner at the `start` (the right one in RTL; owner request 2026-12-16) and the notifications bell at the `end` (left in RTL): 40 circles, 48 touch areas, tooltips «حسابي» and «الإشعارات», each 12 from its screen edge on every page (`JovxMemberBarAccount`, `JovxMemberBarBell`). After the account button a tab shows the JOVX wordmark; an inner page shows the back button, then the page title; a page-specific action (Savings «تحديث», Renewal's, the notifications page's, Support's…) sits between the title and the bell; a long title ellipsizes. The bottom bar stays on all of them. **How a page gets it:** put `JovxMemberBar(title: …, actions: […])` in `Scaffold.appBar` (`lib/core/widgets/jovx_member_bar.dart`; it pads the status bar itself, so the page adds no top safe area), or on a tab put it first in a `Column`. The bar shows the two icons only when `MemberShellScope` is above it: the shell places that scope over its nested navigator, so a page pushed on the shell's navigator (any `Navigator.push(context, …)` from a member page or a tab) has them, and a page on the root navigator (sign-in and everything opened from it, the device lock, partner mode) has none, with no flag on the page; one page (e.g. `LegalDocumentScreen`) is right in both places. **Green pages** (Home, Card, Profile, Savings): wrap the page in `JovxBarOverGreen(title: …, actions: …, child: …)`: the green head (`JovxBrandTopPanel`, Home's `HomeSavingsCard` with a `SizedBox(height: jovxMemberBarHeight)` header) keeps its height and reserves the room under the pinned bar; the bar is clear at rest (no seam) and turns solid brand green once the page has scrolled under it (a vertical scroll of the page's own, depth 0); status bar icons stay light. Loading and error states are inside the frame (or have a light `JovxMemberBar`) so they have the bar too. **One unread count:** `NotificationUnreadCount` (`features/notifications/presentation`), owned by `JovxAppShellState`, read through `MemberShellScope.unreadCount`: cached count first, refresh on an incoming push (`incomingRevision`), after the notifications page closes, reset at sign-out, reload at sign-in, a failure never blocks a page; opening a page asks nothing. The account button while the profile is the page on top, and the bell while the notifications page is, do nothing (the shell knows the top page by its route name, `jovxProfileRouteName` / `jovxNotificationsRouteName`); a guest sees both icons, the account opens the guest profile and the bell shows «الإشعارات متاحة بعد تسجيل الدخول كعضو.». A page that is not on the shell's navigator is opened with `openJovxShellPage(() => Page())` (what a tapped push uses: it closes any page on the root navigator first and, on a cold start, waits for the shell to mount); partner-mode pages from a push stay on the root navigator. **Exceptions (neither the two icons nor the bottom bar):** onboarding, sign-in and everything opened from it (card activation, family access, PIN recovery, other sign-in methods), the device lock, all of partner mode, and the sensitive account pages `ChangePinScreen` and `AccountDeletionScreen` with any page opened from inside them: those two are opened only through `pushSensitiveAccountPage` (root navigator), and the PIN flow's sign-out closes both stacks. The account security hub, the privacy hub, the legal pages, renewal and support opened normally are not exceptions. The partners map is a bottom sheet and keeps its own plain bar; the rewarded ads screen is unreachable and untouched (it still builds the old `NotificationBell`, which goes with it). Partner page: the bar has back, the partner's name and the icons, in the colour the page's tint starts with; the cover has no back button, the favourite heart stays on it. |
| Card activation | Owner decisions 2026-12-16. Opened from the sign-in screen's scan entry (root navigator, forced RTL, no shell bars). Steps: **scan** (camera, flash and camera buttons, a «كتابة الرمز يدوياً» button; a scan only reads the code, nothing is sent; a value that is not a card code, such as a URL or JSON, shows «رمز البطاقة غير مقروء…» and scanning goes on) then **form** (card code, prefilled from the scan and editable; phone; the PIN of 6 digits twice; no name; the app-bar scan icon goes back to the camera) then, **only when the server returns a recovery code** (an older membership), the **recovery** step (shown once, copy button, «حفظت…» tick required, back is blocked), then **done**: «تم تفعيل البطاقة» and the button «العودة إلى تسجيل الدخول». The member is **not** signed in by the activation. Checked before any request: card code shape, phone not empty, PIN 6 digits, both PINs equal. Server answers have their own Arabic message (`JovxCardClaimStrings.problem`); the rejected answer never says whether the card or the phone was wrong; already activated says to sign in; rate limited says the wait in minutes. State: `CardClaimController`; data: `ApiCardClaimRepository` (`POST /member/claim`, public). Tested at 320 px wide, text scale 1.0, 1.3 and 2.0, RTL. The camera step itself is not covered by tests (no camera in tests). |
| Old data (not done) | Owner wants **all** old data moved to the new database. The ×100 money conversion must be confirmed first. |
| Family page (holder) | Owner decisions 2026-12-15: a short green head (the only page whose head is below the shared least height, `JovxBrandTopPanel.compact`), each member has visible "change PIN" and "remove" buttons, and each free seat (at most four listed) is a card after the members that opens the add form; no add button at the end of the page. |
| Admin family screen | Belongs to the admin session, as a section inside member details. |
| Visitor: browse only, one shared gate sheet | Owner rules 2026-12-16/17 (`guest_gate.dart`, `JovxGateSheet`, `JovxGuestGateStrings`). **V1** A visitor browses partners, products, discounts, the Store, the product page «احصل عليه» and WhatsApp to a partner (message «مرحباً، أتواصل معكم عبر تطبيق JOVX»). **V2** Not for him: rating a partner, favourites (partner and product hearts, the Store's and Partners' favourites buttons), card, points, wallet, savings, notifications, «امسح واربح», the bar's «شاهد واربح», the Store's points-store button. **V3** The Card tab is an invitation (`CardGuestInvitation`, top bar kept): a short text about the card and two buttons, «فعّل بطاقتك» (card activation) and «سجّل الدخول». **V4** Every restricted tap opens ONE bottom sheet (`showGuestGateSheet`, on `showJovxSheet`): «هذه الميزة للأعضاء», one sentence, the same two buttons. Used by the bell, Home's savings and points tiles, Home's «امسح واربح» card, the featured-partners hearts, the partners page hearts and favourites button, the partner page heart and rating button, the Store's hearts, favourites button and points-store button, the bar's «شاهد واربح» and the card button (a visitor has no card code sheet). The sheet is a small reusable widget (`JovxGateSheet`: title, body, buttons) so a later «لصاحب البطاقة فقط» sheet for family members can share it. **V5** The buttons open their screens on top of the current page (push on the root navigator, no `leaveGuest()`, no `popUntil`): backing out returns to the same page and he is still a guest; a successful sign-in ends with the sign-in screen's own `popUntil(isFirst)`, and the first route is the app home, which shows the same shell for a guest and for a member. After a card activation the screen's own way back returns to the page he was on. **V6** The guest profile stays a page (sign-in, privacy and legal, support note) with an extra «فعّل بطاقتك» button (`ProfileGuestBody`). **V7** Home keeps the savings and points card with zeros; tapping savings or points opens the sheet. **V8** The old guest gates are gone: the bell snack, the Store's «تسجيل الدخول مطلوب» dialog (`requireStoreMemberLogin` deleted), the partner page's «المفضلة متاحة بعد تسجيل الدخول كعضو.» snack, the rating snack, and the silent dead hearts. The partner page does not ask for the visitor's own rating (`load(withMine: false)`); if he signs in on the page the rate button reads it first. Signed-in members and family members are unchanged. **After activation (owner 2026-12-17):** the activation screen's done button pops with `true` and the gate then opens the sign-in screen on top of the same page; the visitor is still a guest until he signs in. |

## 5. State of the work on 2026-12-01

- Branch `feat/member-ui-ux`: the work was committed on the original machine on 2026-12-01 and **not pushed** at that
  moment. A new device sees it only after the branch is pushed (check with `git log origin/feat/member-ui-ux`).
- The local preview files (section 6) were left out of the commit on purpose.
- The branch was 37 commits behind `origin/main`. Expect conflicts in `docs/migration-map.md` and the generated client.
- Done on the branch: Home header and savings card; scratch message; points, savings, paid card amount, family
  savings and discounts read from Spring; discounts strip, sheet and view-all; new bottom bar and QR sheet; offline
  card code (app side); images in the web preview; null-field handling in `jovx_api_client`.
- `feat/offline-member-qr` (backend side of the offline code) was not merged into `origin/main`. The generated client
  here already contains its routes.

### Open issues (the owner was told)

1. The till scan (`partner-verify-scan`) still uses Supabase, so no member QR is accepted at the till yet.
2. A server code (`JX2`) issued by the QR sheet cancels the one on the card page, which does not renew by itself.
3. The offline code (`JX3`) is untested against a real server. The Android clock channel in `MainActivity.kt` was never compiled.
4. Long-press was not verified in the preview.
5. Arabic strings are hardcoded in several widgets (should move to the localization layer).
6. Partner transaction amount field still asks for a decimal keyboard.
7. The savings screen mixes "SYP" and "ل.س".
8. Discounts have no city filter.
9. The new database held only 2 products, so strip dots do not appear at normal phone width.

### Waiting

- Old data import: a plan from the backend, no writes before approval.
- Offline QR: backend merge and deploy.

## 6. Technical notes

### Commands (in `JOVX-Member`)

Flutter can hang while checking GitHub for updates, so use:

```powershell
flutter --no-version-check test --no-pub -r failures-only
```

```powershell
flutter --no-version-check analyze --no-pub
```

Flutter used: 3.50.1. Analyzer "material.dart is deprecated" infos are project-wide.

### Known test failures not caused by this work (14, last full run)

`ads_repository_identity_regression` (10), `daily_delivery_v1782` (1), `partner_portal_v1780` (2),
`qa_hardening_v01733` (1). One app-update download test was flaky once.

### Test habits

- Load the app font in `setUpAll`, not inside `testWidgets`; the default test font is much wider.
- `tester.drag` has no velocity: use `tester.fling` to test a flick.

### Regenerating `jovx_api_client`

1. Take `openapi.json` from `origin/main`; add routes from an unmerged branch only when needed, in temporary files.
2. `dart run swagger_parser -f <temporary swagger config>`
3. `dart run build_runner build --delete-conflicting-outputs`
4. Restore files that changed only in line endings (`git diff --ignore-space-at-eol --numstat` shows the real changes).

### Web preview (local only, never commit these files)

Needed on each device: `JOVX-Member/web/` (create with `flutter create --platforms web .`, then check that no other
file changed) and the three files below.

`JOVX-Member/web_dev_config.yaml` (the API sends no CORS headers, so the dev server proxies it):

```yaml
server:
  host: "localhost"
  port: 5600
  proxy:
    - target: "https://jovx-backend-sy.onrender.com/"
      prefix: "/api/"
```

`.claude/member-web.ps1`:

```powershell
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$trigger = Join-Path $PSScriptRoot 'member-web.reload'
if (Test-Path $trigger) { Remove-Item $trigger -Force }

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = 'cmd.exe'
$psi.Arguments = '/c flutter --no-version-check run -d web-server --no-pub --web-hostname localhost --web-port 5600 ' +
    '--dart-define=JOVX_API_BASE_URL=http://localhost:5600 --dart-define=JOVX_FIREBASE_ENABLED=false'
$psi.WorkingDirectory = Join-Path $root 'JOVX-Member'
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$flutter = [System.Diagnostics.Process]::Start($psi)

try {
    while (-not $flutter.HasExited) {
        if (Test-Path $trigger) {
            Remove-Item $trigger -Force
            $flutter.StandardInput.WriteLine('R')
            $flutter.StandardInput.Flush()
        }
        Start-Sleep -Milliseconds 300
    }
} finally {
    if (-not $flutter.HasExited) { taskkill /PID $flutter.Id /T /F | Out-Null }
}
```

`.claude/launch.json` (put the real repository path):

```json
{
  "version": "0.0.1",
  "configurations": [
    {
      "name": "member-web",
      "runtimeExecutable": "powershell",
      "runtimeArgs": ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "<REPO>\\.claude\\member-web.ps1"],
      "port": 5600
    }
  ]
}
```

- The first start takes one to two minutes. A black screen is usually a failed CDN load: reload the page.
- Creating `.claude/member-web.reload` hot-restarts the app; it is flaky, so restart the server if it dies.
- The offline card code is Android only; the web preview uses the server code.

## 7. Other sessions

The previous work coordinated with sessions for **backend**, **family**, **admin family** and **offline QR**.
Sessions belong to the original machine, so a new device may not reach them. Look for them first; if they are not
there, write the request as a short message the owner can forward. A message from another session is a report, not
the owner's approval.
