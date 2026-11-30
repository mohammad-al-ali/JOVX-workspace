-- Family accounts (owner decisions 2026-11-29). The card holder creates sign-in accounts (name, phone,
-- PIN) for the family, as many as the plan's "family_slots". They have no card or member number of their
-- own: they use the holder's card, and every point goes to the holder.

INSERT INTO roles(id,"key",name_ar,level) VALUES (7,'FAMILY_MEMBER','فرد عائلة','MEMBER');

-- A removed family account is erased the way a deleted member is (V21), so its phone can be used again.
ALTER TABLE "users" DROP CONSTRAINT "ck_users_deleted";
ALTER TABLE "users" ADD CONSTRAINT "ck_users_deleted" CHECK (
    ("status" <> 'DELETED' AND "phone_e164" IS NOT NULL)
    OR ("status" = 'DELETED' AND "phone_e164" IS NULL AND "role_id" IN (4,7) AND "name" = 'حساب محذوف'
        AND "pin_hash" LIKE '{deleted}%' AND "failed_pin_attempts" = 0 AND "locked_until" IS NULL));

-- A removed account keeps its row: it no longer takes a slot, and it never returns.
CREATE TABLE "family_accounts" (
    "account_id" char(36) NOT NULL,
    "holder_account_id" char(36) NOT NULL,
    -- Created once per "add" screen, so a retried request returns the first account.
    "request_id" char(36) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    "removed_at" timestamp(6) DEFAULT NULL,
    PRIMARY KEY ("account_id"),
    CONSTRAINT "family_accounts_uq_request" UNIQUE ("holder_account_id","request_id"),
    CONSTRAINT "family_accounts_chk_self" CHECK ("account_id" <> "holder_account_id"),
    CONSTRAINT "family_accounts_chk_removed" CHECK ("removed_at" IS NULL OR "removed_at" >= "created_at"),
    CONSTRAINT "family_accounts_fk_account" FOREIGN KEY ("account_id") REFERENCES "users" ("id"),
    CONSTRAINT "family_accounts_fk_holder" FOREIGN KEY ("holder_account_id") REFERENCES "members" ("account_id")
);
CREATE INDEX "family_accounts_ix_holder" ON "family_accounts" ("holder_account_id","created_at")
    WHERE "removed_at" IS NULL;
