-- Product favourites (owner request 2026-12-07). A MEMBER or FAMILY_MEMBER account marks products of the Store
-- as favourites; each account has its own list, and the Store can be narrowed to it. A row only says "this account
-- marked this product": a product that is hidden or deleted later keeps its rows and simply is not listed, so it
-- comes back as a favourite when it is shown again. Completing an account deletion or closing a family account
-- removes that account's rows.
-- Additive only: the code deployed before this migration neither reads nor writes it.

-- The foreign keys to users and products take locks on those tables. Behind a long transaction they would wait
-- while every query on them queues behind; give up after 5 s instead. Flyway runs this file in one transaction,
-- so a timeout rolls everything back and the migration can simply be run again.
SET LOCAL lock_timeout = '5s';

-- The primary key serves both reads: one account's favourites, and "is this product a favourite of this account".
CREATE TABLE "product_favourites" (
    "account_id" char(36) NOT NULL,
    "product_id" char(36) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("account_id","product_id"),
    CONSTRAINT "product_favourites_fk_account" FOREIGN KEY ("account_id") REFERENCES "users" ("id"),
    CONSTRAINT "product_favourites_fk_product" FOREIGN KEY ("product_id") REFERENCES "products" ("id")
);
