-- Notification event tracking: what the recipient did with a notification (opened it, tapped it, reached
-- its destination). One row per notification and type, so a retried report changes nothing. A row lives
-- exactly as long as its notification: the cascade covers the 90-day cleanup and account deletion, also
-- when a report commits while one of them is running. read_at is not affected.

CREATE TABLE "notification_events" (
    "notification_id" char(36) NOT NULL,
    "event_type" varchar(24) NOT NULL,
    -- Optional small flat object from the app; the server caps it before storing and never returns it.
    "metadata" jsonb NOT NULL DEFAULT '{}'::jsonb,
    "occurred_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("notification_id","event_type"),
    CONSTRAINT "notification_events_chk_type" CHECK ("event_type" IN ('OPENED','CLICKED','DESTINATION_OPENED')),
    CONSTRAINT "notification_events_chk_metadata"
      CHECK (jsonb_typeof("metadata") = 'object' AND octet_length("metadata"::text) <= 2048),
    CONSTRAINT "notification_events_fk_notification"
      FOREIGN KEY ("notification_id") REFERENCES "notifications" ("id") ON DELETE CASCADE
);
