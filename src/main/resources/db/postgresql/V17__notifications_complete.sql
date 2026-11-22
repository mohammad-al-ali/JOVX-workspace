-- Completing notifications (user answers 2026-11-22): membership renewal and expiry reminders
-- (7 days before and on the day, 10:00 Damascus), per-kind mutes chosen by members and partners
-- (a muted kind stays in the inbox, without push), and administration messages to members too.

INSERT INTO notification_event_settings(kind,audience) VALUES
 ('MEMBERSHIP_RENEWED','MEMBER'),
 ('MEMBERSHIP_EXPIRING','MEMBER'),
 ('MEMBER_MESSAGE','MEMBER');

CREATE TABLE "notification_mutes" (
    "account_id" char(36) NOT NULL,
    "kind" varchar(40) NOT NULL,
    "updated_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("account_id","kind"),
    CONSTRAINT "notification_mutes_fk_account" FOREIGN KEY ("account_id") REFERENCES "users" ("id"),
    CONSTRAINT "notification_mutes_fk_kind" FOREIGN KEY ("kind") REFERENCES "notification_event_settings" ("kind")
);

ALTER TABLE "admin_messages" ADD COLUMN "audience" varchar(16) NOT NULL DEFAULT 'PARTNERS';
ALTER TABLE "admin_messages" ADD CONSTRAINT "admin_messages_chk_audience"
  CHECK ("audience" IN ('PARTNERS','MEMBERS') AND ("audience" = 'PARTNERS' OR "partner_id" IS NULL));
CREATE INDEX "admin_messages_ix_created" ON "admin_messages" ("created_at" DESC);
CREATE INDEX "notifications_ix_created" ON "notifications" ("created_at");

-- Owned by membership: one reminder per member, term end and stage (D7 = a week before, D0 = the day).
CREATE TABLE "membership_expiry_reminders" (
    "member_account_id" char(36) NOT NULL,
    "expires_at" timestamp(6) NOT NULL,
    "stage" varchar(4) NOT NULL,
    "sent_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("member_account_id","expires_at","stage"),
    CONSTRAINT "membership_expiry_reminders_chk_stage" CHECK ("stage" IN ('D7','D0')),
    CONSTRAINT "membership_expiry_reminders_fk_member" FOREIGN KEY ("member_account_id") REFERENCES "members" ("account_id")
);
