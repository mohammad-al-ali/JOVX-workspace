-- Partner favourites (owner decisions 2026-12-14). A MEMBER or FAMILY_MEMBER account marks partners as favourites;
-- each account has its own list, the favourite is on the partner as a whole (all its stores), and the number of
-- favourites is not limited. A row only says "this account marked this partner": a partner that is suspended or
-- terminated later keeps its rows and simply is not listed, so it comes back as a favourite when it is active again.
-- Completing an account deletion or closing a family account removes that account's rows.
-- Additive only: the code deployed before this migration neither reads nor writes it.

-- The foreign keys to users and partner_owners take locks on those tables. Behind a long transaction they would wait
-- while every query on them queues behind; give up after 5 s instead. Flyway runs this file in one transaction,
-- so a timeout rolls everything back and the migration can simply be run again.
SET LOCAL lock_timeout = '5s';

-- The primary key serves both reads: one account's favourites, and "is this partner a favourite of this account".
CREATE TABLE "partner_favourites" (
    "account_id" char(36) NOT NULL,
    "partner_id" char(36) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("account_id","partner_id"),
    CONSTRAINT "partner_favourites_fk_account" FOREIGN KEY ("account_id") REFERENCES "users" ("id"),
    CONSTRAINT "partner_favourites_fk_partner" FOREIGN KEY ("partner_id") REFERENCES "partner_owners" ("id")
);

-- The reverse lookup: who marked this partner. Not read by this code yet; it keeps a later partner-side count
-- (or a partner removal check) from scanning the table.
CREATE INDEX "partner_favourites_ix_partner" ON "partner_favourites" ("partner_id");
