-- Owner decision 2026-12-23: a partner sets the LOGO of a store and three optional social links from the partner app;
-- members see them. A new logo is public only after administration approves it, so the store keeps its approved logo
-- ("logo_key", which already exists since V8 and has never been written) until then, and the new one waits in
-- "pending_logo_key". WhatsApp is NOT a store field: it stays the partner's contact phone.
-- Additive only: new nullable columns (and one NOT NULL column with a constant default, which PostgreSQL adds without
-- rewriting the table), checks, one index and one notification kind. Code deployed before this migration neither reads
-- nor writes any of them. Existing stores start with no pending logo and no links.
--
-- logo_review_status: NONE (nothing submitted, or the submission was withdrawn), PENDING (waits for administration,
-- pending_logo_key is set), APPROVED (the last submission was approved and now is logo_key), REJECTED (the last
-- submission was refused with logo_review_reason; its object is removed).
--
-- This file is named .pending on purpose: the owner renames it to V46__store_logo_social.sql and applies it with
-- backend-migrate before the code reaches origin/main (V44 and V45 are taken by other branches).

-- ALTER TABLE on partner_stores takes an ACCESS EXCLUSIVE lock. Behind a long transaction it would wait while every
-- query on the table queues behind it; give up after 5 s instead. Flyway runs this file in one transaction, so a
-- timeout rolls everything back and the migration can simply be run again. LOCAL: it ends with this transaction.
SET LOCAL lock_timeout = '5s';

ALTER TABLE "partner_stores"
  ADD COLUMN "instagram_url" varchar(300) DEFAULT NULL,
  ADD COLUMN "facebook_url" varchar(300) DEFAULT NULL,
  ADD COLUMN "website_url" varchar(300) DEFAULT NULL,
  ADD COLUMN "pending_logo_key" varchar(300) DEFAULT NULL,
  ADD COLUMN "logo_review_status" varchar(16) NOT NULL DEFAULT 'NONE',
  ADD COLUMN "logo_review_reason" varchar(300) DEFAULT NULL,
  ADD COLUMN "logo_submitted_at" timestamp(6) DEFAULT NULL,
  ADD COLUMN "logo_reviewed_at" timestamp(6) DEFAULT NULL;

ALTER TABLE "partner_stores"
  ADD CONSTRAINT "partner_stores_chk_logo_review" CHECK ("logo_review_status" IN ('NONE','PENDING','APPROVED','REJECTED')),
  -- A pending object exists exactly while the submission waits.
  ADD CONSTRAINT "partner_stores_chk_logo_pending" CHECK (("logo_review_status" = 'PENDING') = ("pending_logo_key" IS NOT NULL)),
  -- A reason exists exactly after a refusal.
  ADD CONSTRAINT "partner_stores_chk_logo_reason" CHECK (("logo_review_status" = 'REJECTED') = ("logo_review_reason" IS NOT NULL)),
  ADD CONSTRAINT "partner_stores_chk_links" CHECK (
    ("instagram_url" IS NULL OR "instagram_url" ~* '^https?://')
    AND ("facebook_url" IS NULL OR "facebook_url" ~* '^https?://')
    AND ("website_url" IS NULL OR "website_url" ~* '^https?://'));

-- Administration finds the logos waiting for it.
CREATE INDEX "partner_stores_ix_logo_pending" ON "partner_stores" ("partner_id") WHERE "logo_review_status" = 'PENDING';

-- The partner owner hears about the decision (notification kind STORE_LOGO_REVIEWED).
INSERT INTO notification_event_settings(kind,audience) VALUES ('STORE_LOGO_REVIEWED','PARTNER');
