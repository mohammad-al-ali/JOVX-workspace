-- Account deletion (owner decisions 2026-11-25). The member asks, administration processes the request
-- by hand. Completion erases the identity and releases the phone number; payments, sales, the points
-- ledger and audit rows stay, pointing at an account that no longer identifies anyone.

INSERT INTO permissions(id,"key",name_ar,description_ar,level,delegable_to_employee) VALUES
 (42,'account.deletion.manage','معالجة طلبات حذف الحسابات',
  'عرض طلبات حذف حسابات الأعضاء وبدء معالجتها وإتمامها أو تسجيل تعذرها.','ADMIN',FALSE);

-- A deleted account keeps its row (history references it) without a phone, so the unique index no
-- longer holds the number. Every other account still must have one. Only a member (role 4) can be
-- deleted, and the row cannot keep a name, a usable credential or lockout state.
ALTER TABLE "users" ALTER COLUMN "phone_e164" DROP NOT NULL;
ALTER TABLE "users" DROP CONSTRAINT "ck_identity_accounts_status";
ALTER TABLE "users" ADD CONSTRAINT "ck_identity_accounts_status"
    CHECK ("status" IN ('PENDING','ACTIVE','SUSPENDED','DELETED'));
ALTER TABLE "users" ADD CONSTRAINT "ck_users_deleted" CHECK (
    ("status" <> 'DELETED' AND "phone_e164" IS NOT NULL)
    OR ("status" = 'DELETED' AND "phone_e164" IS NULL AND "role_id" = 4 AND "name" = 'حساب محذوف'
        AND "pin_hash" LIKE '{deleted}%' AND "failed_pin_attempts" = 0 AND "locked_until" IS NULL));

-- Deletion is final: no later statement may revive, rename, re-role or remove the row.
CREATE FUNCTION "users_deleted_is_final"() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'a deleted account cannot be changed';
END
$$;
CREATE TRIGGER "users_deleted_final" BEFORE UPDATE OR DELETE ON "users"
    FOR EACH ROW WHEN (OLD."status" = 'DELETED') EXECUTE FUNCTION "users_deleted_is_final"();

-- Membership's own mark: an ended membership with no personal data, hidden from every operation.
ALTER TABLE "members" ADD COLUMN "deleted_at" timestamp(6) DEFAULT NULL;
ALTER TABLE "members" ADD CONSTRAINT "members_chk_deleted"
    CHECK ("deleted_at" IS NULL OR ("birth_date" IS NULL AND "avatar_key" IS NULL));
CREATE FUNCTION "members_deleted_is_final"() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'a deleted membership cannot be changed';
END
$$;
CREATE TRIGGER "members_deleted_final" BEFORE UPDATE OR DELETE ON "members"
    FOR EACH ROW WHEN (OLD."deleted_at" IS NOT NULL) EXECUTE FUNCTION "members_deleted_is_final"();

-- Owned by mediacleanup: stored objects nothing refers to any more, kept until their removal succeeds.
CREATE TABLE "pending_object_deletions" (
    "object_key" varchar(300) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    "attempts" integer NOT NULL DEFAULT 0,
    "next_attempt_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("object_key"),
    CONSTRAINT "pending_object_deletions_chk_key" CHECK (char_length(btrim("object_key")) > 0),
    CONSTRAINT "pending_object_deletions_chk_attempts" CHECK ("attempts" >= 0)
);
CREATE INDEX "pending_object_deletions_ix_due" ON "pending_object_deletions" ("next_attempt_at");

CREATE SEQUENCE "account_deletion_ref_seq" START 1;

-- No free text and no personal data: the source and the error code are fixed-shape values.
CREATE TABLE "account_deletion_requests" (
    "id" char(36) NOT NULL,
    "request_ref" varchar(24) NOT NULL,
    "member_account_id" char(36) NOT NULL,
    "status" varchar(16) NOT NULL,
    "source" varchar(16) NOT NULL,
    "requested_at" timestamp(6) NOT NULL,
    "updated_at" timestamp(6) NOT NULL,
    -- The administrator who made the latest decision; null while only the member has acted.
    "handled_by" char(36) DEFAULT NULL,
    "completed_at" timestamp(6) DEFAULT NULL,
    "error_code" varchar(64) DEFAULT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "account_deletion_requests_uq_ref" UNIQUE ("request_ref"),
    CONSTRAINT "account_deletion_requests_chk_status"
        CHECK ("status" IN ('PENDING','PROCESSING','COMPLETED','CANCELLED','FAILED')),
    CONSTRAINT "account_deletion_requests_chk_source" CHECK ("source" IN ('APP','WEB')),
    CONSTRAINT "account_deletion_requests_chk_completed"
        CHECK (("status" = 'COMPLETED') = ("completed_at" IS NOT NULL)),
    CONSTRAINT "account_deletion_requests_chk_error"
        CHECK (("status" = 'FAILED') = ("error_code" IS NOT NULL)),
    CONSTRAINT "account_deletion_requests_chk_error_code" CHECK ("error_code" ~ '^[A-Z][A-Z0-9_]{0,63}$'),
    CONSTRAINT "account_deletion_requests_chk_handler"
        CHECK ("status" IN ('PENDING','CANCELLED') OR "handled_by" IS NOT NULL),
    CONSTRAINT "account_deletion_requests_fk_member"
        FOREIGN KEY ("member_account_id") REFERENCES "members" ("account_id"),
    CONSTRAINT "account_deletion_requests_fk_handler" FOREIGN KEY ("handled_by") REFERENCES "users" ("id")
);
-- One open request per account, and an account is deleted at most once.
CREATE UNIQUE INDEX "account_deletion_requests_uq_open" ON "account_deletion_requests" ("member_account_id")
    WHERE "status" IN ('PENDING','PROCESSING');
CREATE UNIQUE INDEX "account_deletion_requests_uq_completed" ON "account_deletion_requests" ("member_account_id")
    WHERE "status" = 'COMPLETED';
CREATE INDEX "account_deletion_requests_ix_member"
    ON "account_deletion_requests" ("member_account_id","requested_at" DESC);
CREATE INDEX "account_deletion_requests_ix_status" ON "account_deletion_requests" ("status","requested_at" DESC);
