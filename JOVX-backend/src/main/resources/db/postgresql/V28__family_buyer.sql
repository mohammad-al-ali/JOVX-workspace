-- A family account buys with its own QR code (owner decisions 2026-11-30). The code belongs to the card
-- holder's membership and card; the sale stays the holder's ("member_account_id": points, receipts of the
-- card, deletion) and only records who of the household bought. NULL means the card holder, which is also
-- what every earlier row and every printed-card scan reads.

ALTER TABLE "member_scan_tokens" ADD COLUMN "shown_by_account_id" char(36) DEFAULT NULL;
ALTER TABLE "member_scan_tokens" ADD CONSTRAINT "member_scan_tokens_fk_shown_by"
    FOREIGN KEY ("shown_by_account_id") REFERENCES "users" ("id");
CREATE INDEX "member_scan_tokens_ix_shown_by" ON "member_scan_tokens" ("shown_by_account_id")
    WHERE "shown_by_account_id" IS NOT NULL;

ALTER TABLE "sale_scans" ADD COLUMN "buyer_account_id" char(36) DEFAULT NULL;
ALTER TABLE "sale_scans" ADD CONSTRAINT "sale_scans_fk_buyer"
    FOREIGN KEY ("buyer_account_id") REFERENCES "users" ("id");

ALTER TABLE "sales" ADD COLUMN "buyer_account_id" char(36) DEFAULT NULL;
ALTER TABLE "sales" ADD CONSTRAINT "sales_fk_buyer" FOREIGN KEY ("buyer_account_id") REFERENCES "users" ("id");
ALTER TABLE "sales" ADD CONSTRAINT "sales_chk_buyer" CHECK ("buyer_account_id" <> "member_account_id");
CREATE INDEX "sales_ix_buyer" ON "sales" ("buyer_account_id","created_at" DESC)
    WHERE "buyer_account_id" IS NOT NULL;
