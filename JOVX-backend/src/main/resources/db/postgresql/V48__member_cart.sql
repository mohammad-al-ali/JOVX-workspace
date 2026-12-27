-- PENDING: not applied and not seen by Flyway until the owner renames this file to V48__member_cart.sql.
-- A member's cart is a request list, not a reservation: nothing here holds stock (owner decisions 2026-12-26).
-- One row per account and product. Every row of one account at one store carries the same expiry: a day after the
-- last thing added there.
SET LOCAL lock_timeout = '5s';

CREATE TABLE "member_cart_items" (
    "account_id" char(36) NOT NULL,
    "product_id" char(36) NOT NULL,
    "store_id" char(36) NOT NULL,
    "name" varchar(200) NOT NULL,
    "quantity" integer NOT NULL,
    "added_at" timestamp(6) NOT NULL,
    "expires_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("account_id","product_id"),
    CONSTRAINT "member_cart_items_chk_quantity" CHECK ("quantity" BETWEEN 1 AND 1000),
    CONSTRAINT "member_cart_items_fk_account" FOREIGN KEY ("account_id") REFERENCES "users" ("id"),
    CONSTRAINT "member_cart_items_fk_product" FOREIGN KEY ("product_id") REFERENCES "products" ("id"),
    CONSTRAINT "member_cart_items_fk_store" FOREIGN KEY ("store_id") REFERENCES "partner_stores" ("id")
);
CREATE INDEX "member_cart_items_ix_store" ON "member_cart_items" ("account_id","store_id");

-- A product invoice may now carry free lines (a service or a product that is not in the store): no product id.
ALTER TABLE "sale_lines" ALTER COLUMN "product_id" DROP NOT NULL;
