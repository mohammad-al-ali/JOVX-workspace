# Supabase → Spring data import: inventory (2026-12-14)

Owner decision 2026-12-14: import ALL data from the old Supabase database (owner's estimate: about 100 rows), table by table,
each table only after the owner approves it. This file is the inventory to decide on. It was built read-only from the
repository (no database access). Spring side: Flyway `V1..V39` on `origin/main` (74cbed1).

## Findings that shape everything

1. **The repository has no full legacy schema.** No `CREATE TABLE` exists for the core tables (`profiles`, `memberships`,
   `member_cards`, `partners`, `branches`, `partner_staff`, `transactions`, `points_ledger`, `store_*`, `delivery_*`, `ad_*`,
   `notification_*`). Column lists below are inferred from edge-function queries and are incomplete.
   **A `pg_dump --schema-only` of the live project and per-table row counts are needed from the owner before any mapping is final.**
2. **Money.** Spring stores whole SYP (V5, V6). Legacy shows signs of ×100 storage (`money_scale`, `paid_minor_syp`,
   `earn_minor_syp_per_point`). The scale of each legacy `*_syp` column cannot be proven from the repo. A wrong scale is a 100× error.
3. **Points.** Legacy `points_ledger.points` is ×10; Spring stores whole points. Partner wallet points are already whole.
4. **Spring is not empty.** Production holds test data (a test member with sales, "JOVX Test Partner", 6 stores, "Test plan").
5. **Earlier owner decisions say "not imported"** for several tables (family 2026-11-29 / 2026-12-09, recovery codes, support
   tickets, ad campaigns 2026-12-04, pending renewals 2026-12-13, favourites 2026-12-09, old store orders 2026-12-08).
   Whether "import ALL" overrides them is question G1.

## Global questions (before any table)

- **G1** Does "import ALL" override the earlier "not imported" decisions? Override all / override none / per decision.
- **G2** Are legacy `*_syp` amounts stored ×100 in every table? If not, which tables are not?
- **G3** Delete the existing Spring test data (member, test partner, 6 stores, plan) before importing?
- **G4** Keep the legacy UUIDs as Spring ids?
- **G5** Import only rows created after the legacy go-live cut-off (`system_settings.operational_epoch_v1`), or everything?

## Tables

Verdicts: DIRECT (same meaning) · TRANSFORM (needs conversion) · NO-EQUIVALENT (Spring has no place) ·
OBSOLETE (transient/derived) · OBSOLETE-BY-DECISION (an earlier owner decision dropped it).

### A. Identity

| Legacy | Spring | Verdict |
|---|---|---|
| `auth.users` (the PIN is the Supabase password; alias emails) | `users` | TRANSFORM (PIN hash, see hard points) |
| `profiles` (`full_name`, `phone`, `account_status`) | `users.name`, `phone_e164`, `status` | TRANSFORM |
| `internal_auth_accounts` (`normalized_phone`, `status`, `pin_changed_at`) | `users` | TRANSFORM |
| attempts, rate limits, sessions, refresh tokens | `identity_*` | OBSOLETE |

- **Q1** Copy the Supabase PIN hash so people keep their PIN, or give everyone a new PIN?
- **Q2** Accounts still on a temporary first-login PIN: import or skip?
- **Q3** Revoked accounts: import as SUSPENDED or leave out?

### B. Members, cards, plans, family

| Legacy | Spring | Verdict |
|---|---|---|
| `membership_plans` (`code`, `active`, …) | `membership_plans` | TRANSFORM (price scale, slots, duration from live rows) |
| `memberships` (`member_number`, `status`, `plan_code`, `starts_at`, `expires_at`, `membership_kind`) | `members` (`sold_by` NOT NULL) | TRANSFORM; no legacy seller, no payment row |
| `member_cards`, `physical_card_inventory` (ready/claimed/blocked, `token_hash`) | `member_cards` (`code`, `batch_label`, `registered_by`) | TRANSFORM; secure cards store only a hash, the raw code is unrecoverable |
| `member_balances` | `points_accounts.balance` | TRANSFORM (÷10) |
| `savings_ledger` | derived from `sales.discount_amount` | NO-EQUIVALENT (derivable for partner sales) |
| scan tokens / scan sessions | `member_scan_tokens`, `sale_scans` | OBSOLETE (sessions only to synthesise scans for imported sales) |
| pending renewal requests | `membership_renewal_requests` | OBSOLETE-BY-DECISION (2026-12-13) |
| `family_links`, `family_activation_codes`, family memberships/cards | `family_accounts` | OBSOLETE-BY-DECISION (2026-11-29, 2026-12-09) |

- **Q4** One Spring plan per legacy plan code, or all members on the single existing Spring plan?
- **Q5** Which admin account stands as seller (`sold_by`) of imported members, or a dedicated "import" account?
- **Q6** A zero-amount sale payment row per imported member, or no payment row?
- **Q7** Expired and suspended memberships: import, or only active ones?
- **Q8** Cards known only by a hash: issue new printed cards, or leave those members without a card?
- **Q9** Replacement chains: keep only the current card per member?
- **Q10** Legacy family members: import as Spring family accounts, or leave all?

### C. Partners, branches, staff

| Legacy | Spring | Verdict |
|---|---|---|
| `partners` (`name`, `category` text, `status`, `image_url`, `default_discount_bps`) | `partner_owners` + `partner_stores` + `partner_wallets` | TRANSFORM (bps ÷100; status mapping) |
| `branches` (`name`, `city` text, `address` text, lat/lng) | `partner_stores` (`city_id`, `address_id`, `category_id` FKs) | TRANSFORM (text → reference rows; no hours source) |
| `partner_staff` (owner / manager / cashier, `branch_id` null = all) | `partner_owners.account_id`, `partner_employees` + stores + `user_permissions` | TRANSFORM |
| `jovx_staff` (6 roles, `login_username`, `archive_whatsapp_phone`) | `users` roles SUPER_ADMIN / ADMIN / ADMIN_EMPLOYEE | TRANSFORM (Spring signs in by phone, no username) |
| `store_sellers` | folded into the store; `jovx` seller has none | TRANSFORM / NO-EQUIVALENT |
| `partner_gift_*` | none | NO-EQUIVALENT (rewards) |
| `audit_log` | none | NO-EQUIVALENT |
| `system_settings` | per-feature settings | OBSOLETE |

- **Q11** Import all legacy partners or only active ones? Delete the 6 Spring test stores and the test partner first?
- **Q12** A partner with several `owner` rows: which one becomes the Spring owner (Spring allows one)?
- **Q13** One phone used by a partner owner and by a member: keep it as partner, as member, or give one a different phone?
- **Q14** Manager → employee with which permissions? Cashier → employee with scan + confirm-sale only?
- **Q15** Admins: only the two active ones, or all staff rows? Which phone for each? Which Spring role for finance / partner_ops / membership_ops / support?
- **Q16** Create Spring cities, areas and store categories from the distinct legacy text values?
- **Q17** Leave `audit_log` in the Supabase archive?
- **Q18** Leave `partner_gift_*`?

### D. Wallets

| Legacy | Spring | Verdict |
|---|---|---|
| `partner_points_wallets` | `partner_wallets` | DIRECT after the unit check |
| `partner_points_wallet_entries` | `wallet_ledger` (kind, `balance_after`, `actor_id`) | TRANSFORM (kind derived, balances recomputed) |
| `partner_wallet_topup_requests` | `wallet_requests` TOPUP (`method` NOT NULL) | TRANSFORM |
| `partner_wallet_return_requests` | `wallet_requests` REFUND | TRANSFORM |
| daily low-balance alerts | `wallet_low_balance_alerts` | OBSOLETE |

- **Q19** Import the wallet history, or only one closing-balance row per partner?
- **Q20** Pending top-up and return requests: import as pending, or leave?
- **Q21** Payment method for imported top-ups: OTHER for all?

### E. Sales

| Legacy | Spring | Verdict |
|---|---|---|
| `transactions` (confirmed / reversed, gross / discount / net, bps snapshot) | `sales` (+ `sale_scans`, `card_id`, `seller_id`, `request_id`) | TRANSFORM |
| `partner_product_sales` (one line; `product_id` null for unlisted) | `sale_lines` (`product_id` NOT NULL) | TRANSFORM; unlisted sales have no product and no discount |
| reversals | `sale_cancellations` | TRANSFORM (no member consent in legacy) |
| stats views | derived | OBSOLETE |

- **Q22** All transactions, or only those after the go-live cut-off?
- **Q23** Legacy unlisted sales with zero discount: import as free sales at the partner minimum discount (changes amounts), as a synthetic product line, or leave?
- **Q24** Reversed transactions: import as cancelled, or leave the pair out?
- **Q25** Sales without a card/scan record: create synthetic scans?

### F. Points and rewards

| Legacy | Spring | Verdict |
|---|---|---|
| `points_ledger` (×10, credit/debit, `source_type`) | `points_ledger` (signed whole delta, kind SALE / SALE_CANCELLED) | TRANSFORM |
| `points_purchase_funding_ledger_v2` | none | NO-EQUIVALENT |
| `reward_cycles`, `reward_prizes`, `daily_reward_*` | none | NO-EQUIVALENT (rewards) |

- **Q26** Each ledger row, or one opening-balance row per member?
- **Q27** Fractions below one point after ÷10: round down, round to nearest, or drop the remainder?
- **Q28** Points earned from retired features (store, daily, ads, grocery): keep inside the balance under a `LEGACY_IMPORT` kind?
- **Q29** Leave all reward tables (open claims and deliveries would be lost)?

### G. Store, grocery, delivery

| Legacy | Spring | Verdict |
|---|---|---|
| `store_products` | `products` (21 fixed categories, price > 0) | TRANSFORM for partner products |
| `store_product_images` (WebP, up to 6) | `product_images` (JPEG, max 4, via `ImageStore`) | TRANSFORM (download, convert, upload) |
| `store_orders` and related | none | NO-EQUIVALENT (owner removed the Store orders 2026-12-08) |
| product reviews, events, extras | none | NO-EQUIVALENT |
| old Store favourites | `product_favourites` | OBSOLETE-BY-DECISION (2026-12-09) |
| `smart_merchant_*` | none | OBSOLETE |
| `grocery_*` (about 20 tables), `delivery_*`, couriers | none | NO-EQUIVALENT (grocery, delivery) |

- **Q30** Partner products: only published + approved, or all?
- **Q31** Leave old store orders?
- **Q32** Legacy product category text: map to the 21 Spring categories by an approved table, or all into "منتجات أخرى"?
- **Q33** Leave zero-price / reward-only products?
- **Q34** Take `specs.partner_reward_points` as the Spring product points?
- **Q35** Leave grocery and delivery completely?
- **Q36** Leave courier accounts?

### H. Ads, notifications, support, legal

| Legacy | Spring | Verdict |
|---|---|---|
| `advertisers`, `ad_campaigns`, `ad_creatives`, … | `ad_campaigns` | OBSOLETE-BY-DECISION (2026-12-04) |
| `notification_inbox`, campaigns, events | `notifications` (kept 90 days), `admin_messages` | TRANSFORM or leave |
| `notification_preferences` | `notification_push_settings`, `notification_mutes` | TRANSFORM |
| `notification_device_tokens` | `device_tokens` | DIRECT in shape; devices re-register at sign-in |
| push outbox / delivery log | `notification_outbox` | OBSOLETE |
| `support_tickets`, `support_messages` | same names | OBSOLETE-BY-DECISION |
| legal text, recovery codes | seeded / `identity_recovery_codes` | OBSOLETE / OBSOLETE-BY-DECISION |

- **Q37** Leave all legacy ad data, or import the still-running image campaigns?
- **Q38** Import old notification history? How many days back?
- **Q39** Import device tokens?
- **Q40** Import notification switches and quiet hours?
- **Q41** Leave support tickets?

## Hard points

- **PINs.** Legacy PIN = Supabase Auth password (hash only in `auth.users.encrypted_password`, expected bcrypt; verify on a
  sample row). Spring accepts only `{bcrypt}…` hashes of exactly six digits (`SixDigitPinEncoder`), and its comment demands a
  separately reviewed conversion. Legacy member PIN rules are unknown.
- **Phones.** Spring `users.phone_e164` is unique across all roles; legacy lets one phone be a member and a partner owner.
- **Member numbers.** Spring issues `JVX-%06d` from a sequence; after the import the sequence must be moved past the highest imported number.
- **Card codes.** Spring stores the raw barcode text; legacy secure cards store only its SHA-256.
- **Roles.** Legacy owner / manager / cashier and six admin roles versus Spring PARTNER, PARTNER_EMPLOYEE + permissions, SUPER_ADMIN / ADMIN / ADMIN_EMPLOYEE.
- **Idempotency keys.** Spring `request_id` columns are UUIDs; legacy keys are free text and must be regenerated.
- **Time.** Spring stores UTC without zone; calendar fields are Damascus dates.
- **Images.** Buckets named in code: `store-products`, `ad-creatives`, `smart-merchant-imports`; `partners.image_url` and
  grocery images are plain URLs. Spring `ImageProcessor` takes JPEG/PNG up to 2 MB and outputs JPEG; store logo upload does not exist yet.

## Proposed order (Spring foreign keys)

0. Global decisions, clean Spring test data, schema dump of Supabase.
1. Reference data: cities → areas → store categories; plans.
2. Staff accounts and their permissions (they are `sold_by`, `registered_by`, `actor_id`).
3. Partner owners → partners → wallets → stores → employees → employee stores and permissions.
4. Member accounts → members → cards → payments → points accounts; move `member_number_seq`.
5. Family: skipped unless G1 / Q10 say otherwise.
6. Products → images.
7. Scans → sales → lines → cancellations.
8. Wallet requests → wallet ledger; points ledger (check sums against balances).
9. Notifications and tokens, only if approved. Everything else is left.

## Not knowable from the repository

Row counts and which tables are empty; real column lists and enum values of the core tables; the live money scale; the legacy
member-number format and member PIN rules; phone collisions; the hash format in `auth.users`; which buckets hold files;
whether `operational_epoch_v1` separates test data from real data.
