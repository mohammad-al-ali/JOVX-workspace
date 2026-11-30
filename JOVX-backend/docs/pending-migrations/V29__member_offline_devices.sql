-- Card codes the member's phone makes without a connection (owner decisions 2026-11-30). One phone per
-- account, member or family account: a new enrolment overwrites the row. The device secret is stored
-- encrypted (AES-256-GCM) under a key that exists only in the server's environment, never in this database.
-- "session_id" is the sign-in that enrolled the phone: when that sign-in is withdrawn the row stops working
-- without being touched. It is not a foreign key, so that clearing old sessions never has to look here.

CREATE TABLE "member_offline_devices" (
    "account_id" char(36) NOT NULL,
    -- The card holder; equal to "account_id" unless that is a family account.
    "holder_account_id" char(36) NOT NULL,
    "card_id" char(36) NOT NULL,
    -- 8 random bytes in hex: the start of every code of the phone.
    "device_id" char(16) NOT NULL,
    -- SHA-256 of the app installation's id: the same phone enrolling again is not announced.
    "installation_digest" char(64) NOT NULL,
    "session_id" char(36) NOT NULL,
    "secret_cipher" varchar(120) NOT NULL,
    "enrolled_at" timestamp(6) NOT NULL,
    "last_contact_at" timestamp(6) NOT NULL,
    -- 7 days after the last contact, never later than the membership end known at that contact.
    "expires_at" timestamp(6) NOT NULL,
    -- The newest time step a scan accepted: it and every earlier step are used up.
    "last_step" bigint DEFAULT NULL,
    PRIMARY KEY ("account_id"),
    CONSTRAINT "member_offline_devices_uq_device" UNIQUE ("device_id"),
    CONSTRAINT "member_offline_devices_chk_device" CHECK ("device_id" ~ '^[0-9a-f]{16}$'),
    CONSTRAINT "member_offline_devices_chk_step" CHECK ("last_step" IS NULL OR "last_step" BETWEEN 0 AND 4294967295),
    CONSTRAINT "member_offline_devices_chk_dates" CHECK ("last_contact_at" >= "enrolled_at"),
    CONSTRAINT "member_offline_devices_fk_account" FOREIGN KEY ("account_id") REFERENCES "users" ("id"),
    CONSTRAINT "member_offline_devices_fk_holder" FOREIGN KEY ("holder_account_id") REFERENCES "members" ("account_id"),
    CONSTRAINT "member_offline_devices_fk_card" FOREIGN KEY ("card_id") REFERENCES "member_cards" ("id")
);
CREATE INDEX "member_offline_devices_ix_holder" ON "member_offline_devices" ("holder_account_id");

-- The account hears about a phone it did not enrol before.
INSERT INTO notification_event_settings(kind,audience) VALUES ('OFFLINE_DEVICE_ENROLLED','MEMBER');
