-- One store per partner (owner decisions 2026-12-16). Every partner has exactly one branch (store). The table
-- "partner_stores" stays as it is, so several stores can come back later by dropping one constraint.
--
-- 1. Test data: a partner with several stores keeps its OLDEST store (earliest created_at, then smallest id). The
--    other stores go with everything that depends on them: products and their images, events and favourites, sales
--    with their lines, scans and cancellations, opening hours and employee links. The points and wallet movements of
--    the deleted sales go too (their ledger rows reference the sale id), and the balances are recomputed so they
--    equal the sum of the remaining movements.
-- 2. At most one store per partner (UNIQUE on partner_id).
-- 3. "sales" and "sale_scans" tie partner and store together with one composite key, as "products" already does, so
--    a sale or scan can no longer name a store of another partner.
-- 4. Three missing indexes for the foreign keys and reads of the store catalog.
--
-- NOT additive: the code deployed before this migration still offers "add a store". Apply it with `backend-migrate`
-- before this code reaches main. Every step ends in a constraint or a check, so a surprise rolls the whole file back
-- (Flyway runs it in one transaction) and it can be run again.

-- The constraints below lock the tables they touch. Behind a long transaction they would wait while every query on
-- them queues behind; give up after 5 s instead.
SET LOCAL lock_timeout = '5s';

-- ---- 1. Stores that go: every store except the oldest of its partner ----
CREATE TEMPORARY TABLE "doomed_stores" ON COMMIT DROP AS
SELECT s."id", s."partner_id", s."logo_key"
  FROM "partner_stores" s
 WHERE s."id" <> (SELECT k."id" FROM "partner_stores" k
                   WHERE k."partner_id" = s."partner_id"
                   ORDER BY k."created_at", k."id" LIMIT 1);

-- The store each partner keeps (only partners that had several stores).
CREATE TEMPORARY TABLE "kept_stores" ON COMMIT DROP AS
SELECT DISTINCT d."partner_id",
       (SELECT k."id" FROM "partner_stores" k WHERE k."partner_id" = d."partner_id"
         ORDER BY k."created_at", k."id" LIMIT 1) AS "store_id"
  FROM "doomed_stores" d;

CREATE TEMPORARY TABLE "doomed_scans" ON COMMIT DROP AS
SELECT "id" FROM "sale_scans" WHERE "store_id" IN (SELECT "id" FROM "doomed_stores");

CREATE TEMPORARY TABLE "doomed_sales" ON COMMIT DROP AS
SELECT "id", "member_account_id", "partner_id" FROM "sales"
 WHERE "store_id" IN (SELECT "id" FROM "doomed_stores")
    OR "scan_id" IN (SELECT "id" FROM "doomed_scans");

CREATE TEMPORARY TABLE "doomed_products" ON COMMIT DROP AS
SELECT "id" FROM "products" WHERE "store_id" IN (SELECT "id" FROM "doomed_stores");

-- A sale of a kept store would be left pointing at a deleted scan or product: stop instead of guessing.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM "sales" WHERE "id" NOT IN (SELECT "id" FROM "doomed_sales")
                  AND "scan_id" IN (SELECT "id" FROM "doomed_scans")) THEN
        RAISE EXCEPTION 'V41: a sale that stays points at a scan of a store that goes';
    END IF;
    IF EXISTS (SELECT 1 FROM "sale_lines" WHERE "sale_id" NOT IN (SELECT "id" FROM "doomed_sales")
                  AND "product_id" IN (SELECT "id" FROM "doomed_products")) THEN
        RAISE EXCEPTION 'V41: a sale that stays has a line for a product of a store that goes';
    END IF;
END
$$;

-- Points and wallet movements of the deleted sales. points_ledger.reference_id and wallet_ledger.reference_id hold
-- the SALE id for every kind (SALE, SALE_CANCELLED, SALE_POINTS, SALE_POINTS_RETURNED), also for a cancellation.
CREATE TEMPORARY TABLE "affected_members" ON COMMIT DROP AS
SELECT DISTINCT "member_account_id" FROM "points_ledger"
 WHERE "reference_id" IN (SELECT "id" FROM "doomed_sales");
CREATE TEMPORARY TABLE "affected_wallets" ON COMMIT DROP AS
SELECT DISTINCT "partner_id" FROM "wallet_ledger"
 WHERE "reference_id" IN (SELECT "id" FROM "doomed_sales");

DELETE FROM "points_ledger" WHERE "reference_id" IN (SELECT "id" FROM "doomed_sales");
DELETE FROM "wallet_ledger" WHERE "reference_id" IN (SELECT "id" FROM "doomed_sales");

-- Recompute the running balance of the remaining rows (oldest first, ties by id) and the account balance. A result
-- below zero would break the CHECK on balance_after / balance and roll this file back: that needs a human decision.
UPDATE "points_ledger" l SET "balance_after" = r."running"
  FROM (SELECT "id", SUM("delta") OVER (PARTITION BY "member_account_id" ORDER BY "created_at", "id") AS "running"
          FROM "points_ledger"
         WHERE "member_account_id" IN (SELECT "member_account_id" FROM "affected_members")) r
 WHERE l."id" = r."id" AND l."balance_after" <> r."running";
UPDATE "points_accounts" a
   SET "balance" = COALESCE((SELECT SUM(l."delta") FROM "points_ledger" l WHERE l."member_account_id" = a."member_account_id"), 0)
 WHERE a."member_account_id" IN (SELECT "member_account_id" FROM "affected_members");

UPDATE "wallet_ledger" l SET "balance_after" = r."running"
  FROM (SELECT "id", SUM("delta") OVER (PARTITION BY "partner_id" ORDER BY "created_at", "id") AS "running"
          FROM "wallet_ledger"
         WHERE "partner_id" IN (SELECT "partner_id" FROM "affected_wallets")) r
 WHERE l."id" = r."id" AND l."balance_after" <> r."running";
UPDATE "partner_wallets" w
   SET "balance" = COALESCE((SELECT SUM(l."delta") FROM "wallet_ledger" l WHERE l."partner_id" = w."partner_id"), 0)
 WHERE w."partner_id" IN (SELECT "partner_id" FROM "affected_wallets");

-- Sales and what hangs on them.
DELETE FROM "sale_cancellations" WHERE "sale_id" IN (SELECT "id" FROM "doomed_sales");
DELETE FROM "sale_lines" WHERE "sale_id" IN (SELECT "id" FROM "doomed_sales");
DELETE FROM "sales" WHERE "id" IN (SELECT "id" FROM "doomed_sales");
DELETE FROM "sale_scans" WHERE "id" IN (SELECT "id" FROM "doomed_scans");

-- Products. Their image files and the stores' logos are queued for removal from storage (mediacleanup).
INSERT INTO "pending_object_deletions"("object_key","created_at","attempts","next_attempt_at")
SELECT i."object_key", (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'), 0, (CURRENT_TIMESTAMP AT TIME ZONE 'UTC')
  FROM "product_images" i WHERE i."product_id" IN (SELECT "id" FROM "doomed_products")
ON CONFLICT ("object_key") DO NOTHING;
INSERT INTO "pending_object_deletions"("object_key","created_at","attempts","next_attempt_at")
SELECT d."logo_key", (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'), 0, (CURRENT_TIMESTAMP AT TIME ZONE 'UTC')
  FROM "doomed_stores" d WHERE d."logo_key" IS NOT NULL AND btrim(d."logo_key") <> ''
ON CONFLICT ("object_key") DO NOTHING;

-- An advertisement that pointed at a deleted product is archived and loses its destination (kept for the history).
UPDATE "ad_campaigns"
   SET "destination_type" = 'NONE', "destination_id" = NULL, "status" = 'ARCHIVED',
       "updated_at" = (CURRENT_TIMESTAMP AT TIME ZONE 'UTC')
 WHERE "destination_type" = 'PRODUCT' AND "destination_id" IN (SELECT "id" FROM "doomed_products");

DELETE FROM "product_favourites" WHERE "product_id" IN (SELECT "id" FROM "doomed_products");
DELETE FROM "product_events" WHERE "product_id" IN (SELECT "id" FROM "doomed_products");
DELETE FROM "product_images" WHERE "product_id" IN (SELECT "id" FROM "doomed_products");
DELETE FROM "products" WHERE "id" IN (SELECT "id" FROM "doomed_products");

-- An employee who worked only in a store that goes would be left with no store and could not work: they move to the
-- partner's remaining store (employee links to the deleted stores are removed either way).
INSERT INTO "partner_employee_stores"("user_id","store_id")
SELECT DISTINCT es."user_id", k."store_id"
  FROM "partner_employee_stores" es
  JOIN "doomed_stores" d ON d."id" = es."store_id"
  JOIN "kept_stores" k ON k."partner_id" = d."partner_id"
 WHERE NOT EXISTS (SELECT 1 FROM "partner_employee_stores" x WHERE x."user_id" = es."user_id" AND x."store_id" = k."store_id")
ON CONFLICT DO NOTHING;
DELETE FROM "partner_employee_stores" WHERE "store_id" IN (SELECT "id" FROM "doomed_stores");
DELETE FROM "partner_store_hours" WHERE "store_id" IN (SELECT "id" FROM "doomed_stores");
DELETE FROM "partner_stores" WHERE "id" IN (SELECT "id" FROM "doomed_stores");

-- ---- 2. At most one store per partner ----
-- The unique constraint's index also serves every lookup the old single-column index served.
DROP INDEX "partner_stores_ix_partner";
ALTER TABLE "partner_stores" ADD CONSTRAINT "partner_stores_uq_single" UNIQUE ("partner_id");

-- ---- 3. A sale or a scan names a store of its own partner ----
-- partner_stores_uq_owner (partner_id, id) is the key products_fk_store already uses.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM "sales" x JOIN "partner_stores" s ON s."id" = x."store_id" WHERE s."partner_id" <> x."partner_id")
       OR EXISTS (SELECT 1 FROM "sale_scans" x JOIN "partner_stores" s ON s."id" = x."store_id" WHERE s."partner_id" <> x."partner_id") THEN
        RAISE EXCEPTION 'V41: a sale or a scan names a store of another partner; decide what to do with it before this migration';
    END IF;
END
$$;

ALTER TABLE "sales" DROP CONSTRAINT "sales_fk_store";
ALTER TABLE "sales" ADD CONSTRAINT "sales_fk_store"
    FOREIGN KEY ("partner_id","store_id") REFERENCES "partner_stores" ("partner_id","id");
ALTER TABLE "sale_scans" DROP CONSTRAINT "sale_scans_fk_store";
ALTER TABLE "sale_scans" ADD CONSTRAINT "sale_scans_fk_store"
    FOREIGN KEY ("partner_id","store_id") REFERENCES "partner_stores" ("partner_id","id");

-- ---- 4. Indexes ----
-- The composite keys need a leading (partner_id, store_id) index on the referencing tables.
CREATE INDEX "sales_ix_partner_store" ON "sales" ("partner_id","store_id");
CREATE INDEX "sale_scans_ix_partner_store" ON "sale_scans" ("partner_id","store_id");
-- Reads by store alone.
CREATE INDEX "sale_scans_ix_store" ON "sale_scans" ("store_id");
CREATE INDEX "products_ix_category" ON "products" ("category_id");
-- Deleting a product or listing who marked it (the primary key leads with account_id).
CREATE INDEX "product_favourites_ix_product" ON "product_favourites" ("product_id");
