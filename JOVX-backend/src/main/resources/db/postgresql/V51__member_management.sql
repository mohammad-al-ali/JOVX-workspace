-- Staff manage members (owner, 2026-12-31). A lost or suspended card can be replaced: the old one stays bound to the
-- member and suspended for good, so its code is never sold or used again, and one card per member is the current one.
ALTER TABLE "member_cards" ADD COLUMN "replaced_at" timestamp(6) DEFAULT NULL;
ALTER TABLE "member_cards" ADD CONSTRAINT "member_cards_chk_replaced"
    CHECK ("replaced_at" IS NULL OR "status" = 'SUSPENDED');
DROP INDEX "member_cards_uq_member";
CREATE UNIQUE INDEX "member_cards_uq_member" ON "member_cards" ("member_account_id")
    WHERE "member_account_id" IS NOT NULL AND "replaced_at" IS NULL;
CREATE INDEX "member_cards_ix_member" ON "member_cards" ("member_account_id");

-- A deletion that staff start from the member's file, without a request of the member.
ALTER TABLE "account_deletion_requests" DROP CONSTRAINT "account_deletion_requests_chk_source";
ALTER TABLE "account_deletion_requests" ADD CONSTRAINT "account_deletion_requests_chk_source"
    CHECK ("source" IN ('APP','WEB','ADMIN'));
