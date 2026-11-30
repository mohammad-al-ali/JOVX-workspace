# Migration map: Supabase → Spring

Generated from a scan on 2026-11-23. **Update the row in the same change that moves a feature.**

Status values — Backend: `none` (nothing yet) · `partial` (some endpoints exist, verify coverage) · `done`.
Flutter: `supabase` (still calls Supabase) · `api` (uses generated API client) · `n/a`.

Spring modules that exist: `security`, `membership`, `partners`, `catalog`, `points`, `sales`, `wallets`, `notifications`, `releases`, `legal`, `accountdeletion`, `support`, `memberlocation`, `mediacleanup`.
As of this scan **neither app calls the Spring API yet** (`api/v1` appears nowhere in `lib/`). Both still use Supabase.

**Since the member auth switch (2026-11-24):** the Member app's member session is a Spring session. The legacy client refuses to send it to Supabase
(`FEATURE_NOT_MIGRATED`), so every member-session feature still marked `supabase` below is **not working in the app** until its row is migrated.
Guest/public Supabase calls and the partner and courier sessions are unaffected. Flows that still obtain a Supabase member session
(family login, card `set_pin` / `activate_new_card`) are refused at the end with "this sign-in method is not available in this version yet":
the app accepts a member session only when its refresh token has the Spring shape (`r1.` + 43 base64url characters, `TokenSupport.validRefresh`).
A stored member session without that shape is never sent to the Spring API: the API client does not see it, and the app drops it at the next
start with a "session expired" message, so users upgrading from a Supabase build sign in once again.
Sign-out unregisters the device's push token through the Spring API. When that fails, or the session is already gone, the app deletes the FCM
token instead (a failed delete is retried at the next start, resume or registration), and a partner signed in on the phone registers the new
token. A failed member registration is retried with backoff and on app resume. A device registered by an older build stays
registered on Supabase.

## 0. Foundations (do first)

| # | Task | Status |
|---|---|---|
| F1 | Spring: OpenAPI (springdoc 3.2.1) → `JOVX-backend/docs/openapi/openapi.json`, checked by `OpenApiContractTest`; uniform `ApiError{code,status}` body | **done** (CORS/limits not reviewed) |
| F2 | Generated Dart client package `jovx_api_client` (retrofit + freezed) with shared auth/refresh/error runtime | **done** |
| F3 | Flutter: Riverpod root (`ProviderScope`), secure token store, one Dio with auth + refresh + `ApiFailure` (`core/network/api_providers.dart`) | **done in code** (Member verified; Admin pending). `go_router` deferred until the app shell migrates |
| F4 | `ApiConfig` reads `--dart-define=JOVX_API_BASE_URL` (debug fallback `http://10.0.2.2:18080`, release has none). Hardcoded Supabase URL/key stays until Supabase is retired | **done** (additive); Supabase removal is last |
| F5 | Load Supabase test data into Spring's PostgreSQL (export → import script; no prod data yet) | todo |
| F6 | Storage: image upload/serve through Spring `ImageStore` (replaces `store-image-upload`, `admin-ad-image`, avatars) | partial |

## 1. Auth and accounts

| Legacy (Supabase) | App | Spring module / endpoint | Backend | Flutter |
|---|---|---|---|---|
| `internal-member-login`, `internal-card-auth` | Member | `security` `/api/v1/auth/login` (`username` = phone **or member number** `JVX-…`; profile via `/member/me`) | partial: login done, `internal-card-auth` actions (check, prepare_activation, set_pin, activate_new_card) not ported | **login: api** (`ApiMemberAuthRepository`, also logout). `internal-card-auth` actions: supabase |
| `internal-partner-login`, `partner-first-login-pin` | Member | `security` | partial | supabase |
| `internal-courier-login`, `courier-first-login-pin` | Member | `security` (courier role) | none | supabase |
| `family-member-login`, `family-member-activate`, `member-family` | Member | `membership` `GET`/`POST /member/family-accounts`, `DELETE /member/family-accounts/{accountId}`, `PUT /member/family-accounts/{accountId}/pin` (card holder only); `GET /member/family-profile` (family account); a family account signs in through `/auth/login` with its phone as role `FAMILY_MEMBER`, changes its PIN with `security` `PUT /account/pin` and reads its notifications | partial (V27, apply before deploying; its SQL and the PostgreSQL tests have not run yet). Changed by owner decision 2026-11-29, so the legacy rules were **not** ported: no invitation, activation code, relation or family card. The holder creates each account with a name, a phone and a six-digit PIN and hands them over, up to the plan's `family_slots` (current plan; a smaller plan after a renewal removes nobody and adds nobody), with `requestId` for retries (the same id with another phone is `REQUEST_ID_REUSED`) and 10 calls in 24 hours. Removing closes the account for good and releases its phone; deleting the holder's account closes all of them. A family account has no card and earns no points. It buys with its own QR code of the holder's card (see `member-scan-token`), which is refused while the holder's term has ended or the card is suspended and works again after the renewal; it still signs in and reads savings and points then. The phone is not proven to belong to the family member, and the answer `PHONE_ALREADY_REGISTERED` tells a holder whether a number is registered (bounded by the daily limit). The family page names the holder without phone or card. A forgotten PIN is replaced by the holder (owner decision 2026-11-30); there is no recovery code for a family account. Not done: an administration view, PostgreSQL tests of V27/V28 and of a real family sign-in and sale. Legacy function source for `member-family` is not in the repository | supabase (the generated Dart client has not been regenerated for these routes) |
| `internal-member-activate`, `internal-partner-activate` | Member | `security` / `membership` `/member/claim` | partial: the member claim now answers `200 {recoveryCode}` (was 204); no app calls the Spring claim yet | supabase |
| `internal-member-reset-pin` | Member | `security` public `POST /auth/pin-reset` (`username`, `recoveryCode`, `newPin`) | done (V23, apply before deploying; its SQL and the PostgreSQL tests have not run yet): response `{recoveryCode}`, one error `INVALID_RECOVERY`, 5 attempts per account and address in 15 minutes (200 per account and hour overall) without locking PIN login, `RECOVERY_BUSY` (503) under load; only ACTIVE members. Legacy function source is not in the repository: the code format follows the app, no server rules were ported, and existing Supabase recovery codes are not imported | **api** (`AuthRepository.resetPin`) |
| `internal-admin-login` + Supabase `auth/v1/token` refresh | Admin, Member | `security` `/auth/refresh` | partial | Member session: **api** (Dio interceptor). Partner/courier sessions and Admin: supabase |
| `member-rotate-recovery` | Member | `security` `POST /member/recovery-code/rotation` (`currentPin`) | done (V23, apply before deploying; its SQL and the PostgreSQL tests have not run yet): PIN check shares the login lockout, 5 calls per member and hour (`RATE_LIMITED`); also how existing members get their first code. Legacy function source is not in the repository, so no rules were ported | **api** (`AuthRepository.rotateRecoveryCode`). The code returned by `/member/claim` is not shown yet (card activation section) |
| `member-account-deletion` | Member | `accountdeletion` `GET`/`POST /member/account-deletion` (`currentPin`), `POST /member/account-deletion/cancellation` | done (V21, apply before deploying; a deleted account's picture is removed by a retried queue): response is `{request}` with camelCase fields and UPPER_CASE status. Legacy function source is not in the repository, so no rules were ported; an external (signed-out) deletion page is not covered | **api** (`AccountRepository`; the screen asks for the PIN) |
| `admin-account-deletions` | Admin | `accountdeletion` `GET /admin/account-deletions`, `POST /admin/account-deletions/{id}/processing`, `/completion`, `/failure` (`account.deletion.manage`) | done (V21): manual processing; completion erases the identity, releases the phone and forfeits points and membership. Legacy function source is not in the repository, so no rules were ported | supabase: the records screen only lists |
| `member-me`, `member-avatar` | Member | `membership` `/member/me`, `PUT /member/birth-date`, `PUT`/`DELETE /member/avatar` | partial: `/member/me` returns phone, birth date, account status/created/claimed times, days remaining, plan id, family slots, card id, assignment time, `avatarUrl` and `paidAmount`/`paidCurrency` (what the latest payment, the sale or the latest renewal, recorded: the amount really paid in whole currency units, possibly 0, not the plan's price today; null without a payment; owner decision 2026-11-30); points and savings stay on `/member/points` and `/member/purchases`; no family members. `member-avatar` backend done (V19, public route for local storage); apply V19 before deploying. Legacy function source is not in the repository, so no rules were ported | `member-me`: **api**, including phone, birth date, picture, days remaining and family slots; `/member/birth-date` has no screen yet. `member-avatar`: **api** (upload and removal) |

## 2. Membership, cards, codes

| Legacy | App | Spring | Backend | Flutter |
|---|---|---|---|---|
| `admin-cards`, `admin-create-activation-code`, `membership-renewal`, `admin-membership-review` | Admin | `membership` `/admin/member-cards`, `/admin/members/*`, `/membership-plans` | partial | supabase |
| `admin-member-details` | Admin | `membership` `/admin/members/{id}` | partial | supabase |
| `member-scan-token` | Member | `membership` `POST /member/scan-token` (`MEMBER` or `FAMILY_MEMBER`) / `sales` | partial. A family account's code (V28, apply after V27 and before deploying; its SQL and the PostgreSQL tests have not run yet) belongs to the holder's membership and card: the sale keeps the holder as member and records the family account as buyer (`buyerName` on receipts), the points go to the holder, the receipt notification goes to the buyer only, and the holder or the buyer answers a cancellation request (`/member/cancellations*`; the points leave the holder). A new code ends the earlier unused code of the same person only; a family account removed after its code was issued buys nothing: the scan is refused, and an invoice for a scan made before the removal answers 409 `FAMILY_ACCOUNT_REMOVED`. The partner side sees the family buyer's name on the receipt; it is empty once that account is removed. A family account has the member mute switches (`/notifications/preferences`) but no quiet hours. Owner decisions 2026-11-30; nothing of this existed in the legacy functions | supabase |

## 3. Partners, stores, wallets, sales (POS)

| Legacy | App | Spring | Backend | Flutter |
|---|---|---|---|---|
| `admin-partners`, `admin-create-partner-with-pin`, `partner-profile`, `partner-me`, `partner-location` | Admin, Member | `partners` | partial | supabase |
| `partner-store`, `admin-store`, `smart-merchant*`, `store-image-upload` | Both | `partners` + `catalog` | partial | supabase |
| `partner-quote`, `partner-verify-scan`, `partner-transaction`, `partner-reversal`, `partner-stats` | Member (partner mode) | `sales` `/partner/sales/*` | partial | supabase |
| partner wallets (`partner_wallet_screen`) | Admin | `wallets` `/admin/wallets/*`, `/partner/wallet` | partial | supabase |

## 4. Catalog, store, orders

| Legacy | App | Spring | Backend | Flutter |
|---|---|---|---|---|
| `store-catalog`, `public-app-catalog`, `store-events`, `store-member-extras` | Member | `catalog` `/public/*` | partial. Home "Biggest discounts" (phase 1, owner decisions 2026-11-30): `GET /public/home/top-discounts?cityId=&limit=` returns the list already ranked (`{items}`, up to 8, `limit` 1..8), replacing the ranking the app does on `store-catalog` data; no migration. Rules: exact discount percent (ties: larger saving, then id), floor `TOP_DISCOUNTS_MINIMUM_PERCENT` (5), in stock (untracked counts), one product per partner, the two strongest product categories then a daily category rotation (Damascus day, computed from what is eligible now), the city first and other cities fill the rest, candidates kept in Redis (`REDIS_URL`, `common.cache.SharedCache`) for at most one hour and dropped after the commit of every product, category, store or partner change that touches the list (`partners` publishes `PartnerListingChanged`); without `REDIS_URL`, or while Redis does not answer, every request computes from the database. The Redis commands have not run against a Redis server yet. Featured partners are not built: `featured` is always false and their three slots join the general ones. `/public/products` gained `sort=DISCOUNT_PERCENT_DESC` and the fields `categoryId`, `discountPercent` (the "view all" page: an order only). The SQL and the invalidation counts ran in the PostgreSQL tests on 2026-11-30 (`PartnerJourneyTest` 134/134, PostgreSQL 18) | supabase (the app still ranks `store-catalog` data itself; the Dart client is not regenerated yet) |
| `admin-product-review`, `admin-manage`, `admin-inventory` | Admin | `catalog` `/admin/catalog/*` | partial | supabase |
| `member-store`, `member-checkout`, `member-fulfillment`, `partner-fulfillment`, `admin-orders` | Both | new `orders` module | none | supabase |

## 5. Grocery and delivery (largest legacy SQL backlog)

| Legacy | App | Spring | Backend | Flutter |
|---|---|---|---|---|
| `admin-grocery`, `admin-grocery-orders`, grocery SQL (`backend_migrations/20260827*`, `20260828*`) | Both | new `grocery` module | none | supabase |
| `courier-delivery`, `delivery-route`, `admin-delivery-ops`, delivery OTP/requeue SQL | Both | new `delivery` module | none | supabase |

## 6. Points, rewards, daily rewards, savings, ads

| Legacy | App | Spring | Backend | Flutter |
|---|---|---|---|---|
| `member-points`, `member-points-missions`, `admin-points`, `admin-points-missions` | Both | `points` `/member/points*` | partial | supabase |
| `member-daily-rewards`, `admin-daily-rewards`, `admin-rewards`, `admin-rewards-package` | Both | new `rewards` module | none | supabase |
| `member-savings` | Member | `sales` `GET /member/savings` (`MEMBER` or `FAMILY_MEMBER`); `points` `GET /member/points` now also answers a family account with the card holder's balance | done for partner sales (needs V27 and V28). Returns `holder`, `householdSize`, `familySavings`, `personalSavings`, `purchases` and `items` over every completed sale since the start. Ported: the holder reads the household total and the purchases, a family account reads its own figures plus the household total, cancelled sales are not counted. Changed by owner decision 2026-11-29: no month figures, a family account sees the holder's points balance (not the history). `personalSavings` and `purchases` follow who bought: a family account's are the sales started by its own QR code (needs V28), the holder's every other sale, the printed card included; the holder's `items` list every purchase of the card. Dropped (no Spring source yet): store and grocery orders, `summary.*` counts, `days_remaining` and `member_number` (on `/member/me`) | supabase: the Home savings card still reads the legacy function (the generated Dart client has not been regenerated for this route) |
| `member-experience`, `member-personal-assistant`, `member-home-bootstrap` | Member | aggregate read endpoints per module | none | supabase |
| `jovx-ads`, `jovx-ad-offer`, `admin-ads`, `admin-ad-image` (+ ad rewarded-views RLS SQL) | Both | new `ads` module | none | supabase |

## 7. Notifications, support, legal, releases

| Legacy | App | Spring | Backend | Flutter |
|---|---|---|---|---|
| `member-notifications`, `admin-notifications`, `notification-scheduler`, push tokens | Both | `notifications` `/notifications*`, `/devices/token/removal` | partial. `member-notifications` event tracking: `POST /notifications/{id}/events` (`OPENED`, `CLICKED`, `DESTINATION_OPENED`), event counts added to `/admin/notification-stats` (V24, apply before deploying; its SQL and the PostgreSQL tests have not run yet). Ported: recipient only, same 404 otherwise. Changed: a repeated type is ignored, metadata is capped, and no event marks the notification opened or read (legacy `opened_at` was separate from `read_at`, which the app sets with its own `mark_read`). Dropped: `converted`, `dismissed`, `campaign_id`, the family-account `prizes` filter. Extension (V26, apply after V25 and before deploying; its SQL and the PostgreSQL tests have not run yet): `GET /notifications/weekly`, `GET`/`PUT /notifications/settings` (member), server-derived `category`/`actionType`/`actionValue`/`priority` on items and push data, device `appVersion`/`locale`, reading a support ticket reads its reply notifications. Ported: Saturday weeks in Damascus time (legacy used a fixed +3 h), offset 0..5200, `INVALID_WEEK`/`INVALID_CURSOR`, 30 per page newest first with an id tiebreak, the unread summary fields, the category switches and quiet-hour defaults (22:00 to 08:00, off), push only for a switched-off category. Changed: settings are saved whole in camelCase; `membership` and `account` have no switch; the cursor id is a plain UUID; support appears as `SUPPORT_REPLY` notifications without ticket text and is counted that way; `jovx` counts administration messages only and `total` every unread notification; quiet hours exempt the cancellation request, last at most 16 hours and are re-checked every 15 minutes. Dropped (no Spring source yet): offers, partners, prizes, store and order items (`store` and `rewards` counts are 0), campaigns, expiry, images, product fields, the frequency cap, the family-account filter, device `device_id`/`timezone`/`notifications_enabled` | Member: **api** (weekly inbox, read, settings, events, device registration, camelCase push data). Partner mode and Admin: supabase |
| `support-member` | Member | `support` `GET`/`POST /member/support/tickets`, `GET /member/support/tickets/{id}`, `POST .../{id}/messages`, `/read`, `/closure` | done (V22, apply before deploying; its SQL and the PostgreSQL tests have not run yet): `requestId` on create and reply, 3 open tickets, 20 messages per hour, reading is explicit (`/read`), statuses are UPPER_CASE and the support side is `SUPPORT`; account deletion removes the tickets. Legacy function source is not in the repository: statuses and text lengths follow the app, no server rules were ported, and existing Supabase tickets are not imported | **api** (`SupportRepository`: request ids on create and reply, explicit read, new error codes) |
| `support-admin` | Admin | `support` `GET /admin/support/tickets?status=`, `GET .../{id}`, `POST .../{id}/messages`, `/read`, `/closure`, `/reopening` (`support.manage`) | done (V22; its SQL and the PostgreSQL tests have not run yet): a reply notifies the member (`SUPPORT_REPLY`, no ticket text). Legacy function source is not in the repository, so no rules were ported | supabase |
| none (new feature) | Member, Admin | `memberlocation` `GET`/`PUT`/`DELETE /member/location`, `GET /admin/reports/member-locations` (`member.location.report`) | done (V25, apply before deploying; its SQL and the PostgreSQL tests have not run yet): latest position only, saved with consent; no response returns coordinates (the member sees when it was saved); a removal blocks captures up to 2 minutes after it; administration gets one snapshot per Damascus day of rounded counts per 0.1 degree square over current card holders (do not combine `member.location.report` with `member.manage`). New in Spring, so no legacy rules were ported or dropped | Member: **api** (`features/member_location`, card on the account screen; ship only after the privacy policy covers it). Admin: none |
| `jovx-legal` | Member | `legal` `GET /public/legal-documents/{terms,privacy}?locale=`, admin `GET`/`PUT /admin/legal-documents*` (`legal.manage`) | done for these two documents (V20, apply before deploying): versioned, only `ar` seeded from the app's bundled text, `ku`/`en` fall back to `ar` until published. Legacy function source is not in the repository, so no rules or web pages were ported (including any account-deletion page it served) | **api**: `legal_document_screen.dart` shows the published text, with the bundled copy when the server does not answer. `AccountRepository.legalUri` (no caller in `lib/`) still names the old function |
| app updates | Both | `releases` `/app-updates` | done | Member: **api** (`features/app_update`: check, verified download, install). Admin: **api** (same feature, `app=admin`) |

## Suggested order

1. Foundations F1–F5.
2. Auth (section 1) — everything else depends on it.
3. Read-only: catalog (4), public partners, releases, notifications read.
4. Partner/POS and wallets (3), points (6).
5. Orders, grocery, delivery, rewards, ads (4–6) — highest risk; idempotency + strong tests.
6. Delete legacy folders and Supabase config; archive this file's finished rows.
