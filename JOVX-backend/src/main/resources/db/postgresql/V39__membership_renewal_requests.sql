-- Owner decisions 2026-12-13: the member's renewal request and its review move from Supabase
-- (membership-renewal) to Spring. The member asks for a renewal of the plan they hold, at that plan's price and
-- duration; staff with member.manage approve it once paid (recording the payment like a direct renewal, with this
-- request's id as the payment's request id) or reject it with a reason. Pending requests left in Supabase are not
-- imported. Additive: code deployed before this migration never reads the table.
CREATE TABLE "membership_renewal_requests" (
    "id" char(36) NOT NULL,
    "client_key" char(36) NOT NULL,
    "member_account_id" char(36) NOT NULL,
    "plan_id" char(36) NOT NULL,
    "price_amount" bigint NOT NULL,
    "currency" char(3) NOT NULL,
    "duration_months" smallint NOT NULL,
    "previous_expires_at" timestamp(6) NOT NULL,
    "status" varchar(16) NOT NULL,
    "requested_at" timestamp(6) NOT NULL,
    "reviewed_by" char(36) DEFAULT NULL,
    "reviewed_at" timestamp(6) DEFAULT NULL,
    "review_note" varchar(500) DEFAULT NULL,
    "new_expires_at" timestamp(6) DEFAULT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "membership_renewal_requests_uq_client" UNIQUE ("member_account_id", "client_key"),
    CONSTRAINT "membership_renewal_requests_chk_status" CHECK ("status" IN ('PENDING','APPROVED','REJECTED','CANCELLED')),
    CONSTRAINT "membership_renewal_requests_chk_price" CHECK ("price_amount" >= 0),
    CONSTRAINT "membership_renewal_requests_chk_currency" CHECK ("currency" ~ '^[A-Z]{3}$'),
    CONSTRAINT "membership_renewal_requests_chk_duration" CHECK ("duration_months" BETWEEN 1 AND 120),
    CONSTRAINT "membership_renewal_requests_fk_member" FOREIGN KEY ("member_account_id") REFERENCES "members" ("account_id"),
    CONSTRAINT "membership_renewal_requests_fk_plan" FOREIGN KEY ("plan_id") REFERENCES "membership_plans" ("id"),
    CONSTRAINT "membership_renewal_requests_fk_reviewer" FOREIGN KEY ("reviewed_by") REFERENCES "users" ("id")
);
-- At most one pending request per member.
CREATE UNIQUE INDEX "membership_renewal_requests_uq_pending" ON "membership_renewal_requests" ("member_account_id")
    WHERE "status" = 'PENDING';
CREATE INDEX "membership_renewal_requests_ix_status" ON "membership_renewal_requests" ("status", "requested_at");
CREATE INDEX "membership_renewal_requests_ix_member" ON "membership_renewal_requests" ("member_account_id", "requested_at");
