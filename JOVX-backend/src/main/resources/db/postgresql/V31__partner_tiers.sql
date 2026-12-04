-- Partner tiers (owner decisions 2026-12-01). A partner (all its stores) can be GOLD, SILVER or BRONZE; no tier
-- means regular. Only administration sets it, always with an expiry date: at the end of that day (Asia/Damascus)
-- the partner is regular again. Nothing is rewritten when it expires: the server compares "tier_until" with
-- today's Damascus date on every read, so an expired row is simply ignored.
-- Additive only: the code deployed before this migration neither reads nor writes any of it.

-- ALTER TABLE on partner_owners and sales takes an ACCESS EXCLUSIVE lock. Behind a long transaction it would wait
-- while every query on those tables queues behind it; give up after 5 s instead. Flyway runs this file in one
-- transaction, so a timeout rolls everything back and the migration can simply be run again. LOCAL: it ends with
-- this transaction and does not carry over to later migrations on the same connection.
SET LOCAL lock_timeout = '5s';

INSERT INTO permissions(id,"key",name_ar,description_ar,level,delegable_to_employee) VALUES
 (45,'partner.tier.manage','إدارة تصنيف الشركاء','منح الشريك تصنيفًا ذهبيًا أو فضيًا أو برونزيًا بتاريخ انتهاء، أو إعادته عاديًا.','ADMIN',FALSE);

-- The current tier. The three columns are all empty (regular) or all set.
ALTER TABLE "partner_owners" ADD COLUMN "tier" varchar(8) DEFAULT NULL;
-- Last day (Damascus date) the tier applies, inclusive.
ALTER TABLE "partner_owners" ADD COLUMN "tier_until" date DEFAULT NULL;
-- When the partner entered this tier; kept when only the expiry is extended. Orders the daily rotation.
ALTER TABLE "partner_owners" ADD COLUMN "tier_since" timestamp(6) DEFAULT NULL;
ALTER TABLE "partner_owners" ADD CONSTRAINT "partner_owners_chk_tier"
  CHECK ("tier" IS NULL OR "tier" IN ('GOLD','SILVER','BRONZE'));
ALTER TABLE "partner_owners" ADD CONSTRAINT "partner_owners_chk_tier_set"
  CHECK (("tier" IS NULL AND "tier_until" IS NULL AND "tier_since" IS NULL)
      OR ("tier" IS NOT NULL AND "tier_until" IS NOT NULL AND "tier_since" IS NOT NULL));

-- Every change by administration. An empty "tier" records "made regular". "old_tier" and "old_until" are what was
-- in force just before (empty: the partner was regular), so the history shows what changed, not only the result.
CREATE TABLE "partner_tier_changes" (
    "id" char(36) NOT NULL,
    "partner_id" char(36) NOT NULL,
    "tier" varchar(8) DEFAULT NULL,
    "tier_until" date DEFAULT NULL,
    "old_tier" varchar(8) DEFAULT NULL,
    "old_until" date DEFAULT NULL,
    "actor_id" char(36) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "partner_tier_changes_chk_tier" CHECK ("tier" IS NULL OR "tier" IN ('GOLD','SILVER','BRONZE')),
    CONSTRAINT "partner_tier_changes_chk_until" CHECK (("tier" IS NULL) = ("tier_until" IS NULL)),
    CONSTRAINT "partner_tier_changes_chk_old_tier" CHECK ("old_tier" IS NULL OR "old_tier" IN ('GOLD','SILVER','BRONZE')),
    CONSTRAINT "partner_tier_changes_chk_old_until" CHECK (("old_tier" IS NULL) = ("old_until" IS NULL)),
    CONSTRAINT "partner_tier_changes_fk_partner" FOREIGN KEY ("partner_id") REFERENCES "partner_owners" ("id"),
    CONSTRAINT "partner_tier_changes_fk_actor" FOREIGN KEY ("actor_id") REFERENCES "users" ("id")
);
CREATE INDEX "partner_tier_changes_ix_partner" ON "partner_tier_changes" ("partner_id","created_at" DESC);

-- The tier the partner had when the sale was made (empty: regular). The points of the sale already carry it.
ALTER TABLE "sales" ADD COLUMN "partner_tier" varchar(8) DEFAULT NULL;
-- NOT VALID then VALIDATE: the new column is empty everywhere, and validating separately does not hold the long
-- lock a plain ADD CONSTRAINT takes while it scans the whole sales table.
ALTER TABLE "sales" ADD CONSTRAINT "sales_chk_partner_tier"
  CHECK ("partner_tier" IS NULL OR "partner_tier" IN ('GOLD','SILVER','BRONZE')) NOT VALID;
ALTER TABLE "sales" VALIDATE CONSTRAINT "sales_chk_partner_tier";
