-- Member notification settings (owner decisions 2026-11-26): push switches per category and quiet hours.
-- A switched-off category blocks the push only, the notification still reaches the inbox; quiet hours delay
-- a push to the end of the window, except a request to cancel a purchase. Membership and account pushes
-- have no switch. No row means the defaults: every category on, quiet hours off. Completing an account
-- deletion removes the row.

CREATE TABLE "notification_push_settings" (
    "account_id" char(36) NOT NULL,
    "offers" boolean NOT NULL DEFAULT TRUE,
    "partners" boolean NOT NULL DEFAULT TRUE,
    "prizes" boolean NOT NULL DEFAULT TRUE,
    "store" boolean NOT NULL DEFAULT TRUE,
    "savings" boolean NOT NULL DEFAULT TRUE,
    "orders" boolean NOT NULL DEFAULT TRUE,
    "support" boolean NOT NULL DEFAULT TRUE,
    "quiet_enabled" boolean NOT NULL DEFAULT FALSE,
    -- Damascus wall-clock minutes; the start is inside the window, the end is not, and it may pass midnight.
    -- It lasts at least a minute and at most 16 hours.
    "quiet_start" time(0) NOT NULL DEFAULT '22:00',
    "quiet_end" time(0) NOT NULL DEFAULT '08:00',
    "updated_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("account_id"),
    CONSTRAINT "notification_push_settings_chk_window" CHECK (
        (EXTRACT(EPOCH FROM ("quiet_end" - "quiet_start"))::integer + 86400) % 86400 BETWEEN 60 AND 57600),
    CONSTRAINT "notification_push_settings_chk_minutes" CHECK (
        EXTRACT(SECOND FROM "quiet_start") = 0 AND EXTRACT(SECOND FROM "quiet_end") = 0),
    CONSTRAINT "notification_push_settings_fk_account" FOREIGN KEY ("account_id") REFERENCES "users" ("id")
);

-- What the app reported when it last registered the token. Stored only; nothing depends on it yet.
ALTER TABLE "device_tokens" ADD COLUMN "app_version" varchar(64) DEFAULT NULL;
ALTER TABLE "device_tokens" ADD COLUMN "locale" varchar(32) DEFAULT NULL;
