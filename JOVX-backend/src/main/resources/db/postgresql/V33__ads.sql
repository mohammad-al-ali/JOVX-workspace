-- Ad spaces, phase 1 (owner decisions 2026-12-04). Three fixed places in the member app (HOME_TOP, PARTNERS_LIST,
-- STORE_TOP), each with an on/off switch held by administration. A campaign has a title, an optional subtitle, one
-- image, a destination (a partner, a store product or nothing), the places it appears in, a start and an end (UTC),
-- a priority 1..100 and a status. Views and clicks are counted per campaign, place and Damascus day; no member and no
-- device is recorded. No city targeting, prices or rewarded video; legacy Supabase campaigns are not moved.
-- Additive only: the code deployed before this migration neither reads nor writes any of it.

-- Only new tables and one new permission row; nothing existing is altered. Kept for the same reason as V31/V32:
-- never queue behind a long transaction, give up after 5 s (Flyway runs this file in one transaction, so a timeout
-- rolls everything back and the migration can simply be run again).
SET LOCAL lock_timeout = '5s';

INSERT INTO permissions(id,"key",name_ar,description_ar,level,delegable_to_employee) VALUES
 (46,'ads.manage','إدارة الإعلانات','تشغيل أماكن الإعلانات وإيقافها، وإنشاء الحملات الإعلانية وتعديلها وإيقافها مؤقتًا وأرشفتها، ورفع صورها وقراءة أعداد المشاهدات والنقرات.','ADMIN',FALSE);

-- The fixed places. "enabled" FALSE: the place answers an empty list whatever campaigns it has.
CREATE TABLE "ad_placements" (
    "code" varchar(16) NOT NULL,
    "enabled" boolean NOT NULL,
    "updated_at" timestamp(6) NOT NULL,
    "updated_by" char(36) DEFAULT NULL,
    PRIMARY KEY ("code"),
    CONSTRAINT "ad_placements_chk_code" CHECK ("code" IN ('HOME_TOP','PARTNERS_LIST','STORE_TOP')),
    CONSTRAINT "ad_placements_fk_updated_by" FOREIGN KEY ("updated_by") REFERENCES "users" ("id")
);
INSERT INTO "ad_placements"("code","enabled","updated_at") VALUES
 ('HOME_TOP',TRUE,(CURRENT_TIMESTAMP AT TIME ZONE 'UTC')),
 ('PARTNERS_LIST',TRUE,(CURRENT_TIMESTAMP AT TIME ZONE 'UTC')),
 ('STORE_TOP',TRUE,(CURRENT_TIMESTAMP AT TIME ZONE 'UTC'));

-- "request_id": the client's key for the creating call, so a retried creation returns the same campaign.
-- "image_key": the stored object; empty until the first upload, and a campaign without an image is never shown.
-- "destination_id": a partner id (PARTNER) or a store product id (PRODUCT); empty for NONE. Checked by the server
-- through the partners and catalog modules, so there is no foreign key into their tables.
-- "starts_at" inclusive, "ends_at" exclusive, both UTC. The server limits the window to 366 days.
CREATE TABLE "ad_campaigns" (
    "id" char(36) NOT NULL,
    "request_id" char(36) NOT NULL,
    "title" varchar(80) NOT NULL,
    "subtitle" varchar(160) DEFAULT NULL,
    "image_key" varchar(200) DEFAULT NULL,
    "destination_type" varchar(8) NOT NULL,
    "destination_id" char(36) DEFAULT NULL,
    "starts_at" timestamp(6) NOT NULL,
    "ends_at" timestamp(6) NOT NULL,
    "priority" smallint NOT NULL,
    "status" varchar(8) NOT NULL,
    "created_by" char(36) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    "updated_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "ad_campaigns_uq_request" UNIQUE ("request_id"),
    CONSTRAINT "ad_campaigns_chk_title" CHECK (char_length(trim("title")) > 0),
    CONSTRAINT "ad_campaigns_chk_destination_type" CHECK ("destination_type" IN ('PARTNER','PRODUCT','NONE')),
    CONSTRAINT "ad_campaigns_chk_destination" CHECK (("destination_type" = 'NONE') = ("destination_id" IS NULL)),
    CONSTRAINT "ad_campaigns_chk_window" CHECK ("ends_at" > "starts_at"),
    CONSTRAINT "ad_campaigns_chk_priority" CHECK ("priority" BETWEEN 1 AND 100),
    CONSTRAINT "ad_campaigns_chk_status" CHECK ("status" IN ('ACTIVE','PAUSED','ARCHIVED')),
    CONSTRAINT "ad_campaigns_fk_created_by" FOREIGN KEY ("created_by") REFERENCES "users" ("id")
);
CREATE INDEX "ad_campaigns_ix_status_ends" ON "ad_campaigns" ("status","ends_at");
CREATE INDEX "ad_campaigns_ix_created" ON "ad_campaigns" ("created_at" DESC,"id");

-- The places a campaign appears in (at least one, kept by the server).
CREATE TABLE "ad_campaign_placements" (
    "campaign_id" char(36) NOT NULL,
    "placement" varchar(16) NOT NULL,
    PRIMARY KEY ("campaign_id","placement"),
    CONSTRAINT "ad_campaign_placements_fk_campaign" FOREIGN KEY ("campaign_id") REFERENCES "ad_campaigns" ("id"),
    CONSTRAINT "ad_campaign_placements_fk_placement" FOREIGN KEY ("placement") REFERENCES "ad_placements" ("code")
);
CREATE INDEX "ad_campaign_placements_ix_placement" ON "ad_campaign_placements" ("placement","campaign_id");

-- Views and clicks per campaign, place and day (the Damascus calendar day of the event). Counts only.
CREATE TABLE "ad_daily_counts" (
    "campaign_id" char(36) NOT NULL,
    "placement" varchar(16) NOT NULL,
    "day" date NOT NULL,
    "views" bigint NOT NULL DEFAULT 0,
    "clicks" bigint NOT NULL DEFAULT 0,
    PRIMARY KEY ("campaign_id","placement","day"),
    CONSTRAINT "ad_daily_counts_chk_counts" CHECK ("views" >= 0 AND "clicks" >= 0),
    -- Not tied to the campaign's current places: a place removed later keeps the counts it already had.
    CONSTRAINT "ad_daily_counts_fk_campaign" FOREIGN KEY ("campaign_id") REFERENCES "ad_campaigns" ("id"),
    CONSTRAINT "ad_daily_counts_fk_placement" FOREIGN KEY ("placement") REFERENCES "ad_placements" ("code")
);

-- Event ids already counted, so a retried event is counted once. Only the id and the time are kept, and rows older
-- than two days are deleted every day (AdEventReceiptCleanup).
CREATE TABLE "ad_event_receipts" (
    "event_id" char(36) NOT NULL,
    "received_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("event_id")
);
CREATE INDEX "ad_event_receipts_ix_received" ON "ad_event_receipts" ("received_at");

-- Every administration change. "campaign_id" or "placement" names what changed.
CREATE TABLE "ad_admin_events" (
    "id" char(36) NOT NULL,
    "campaign_id" char(36) DEFAULT NULL,
    "placement" varchar(16) DEFAULT NULL,
    "actor_id" char(36) NOT NULL,
    "action" varchar(32) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "ad_admin_events_chk_target" CHECK ("campaign_id" IS NOT NULL OR "placement" IS NOT NULL),
    CONSTRAINT "ad_admin_events_fk_campaign" FOREIGN KEY ("campaign_id") REFERENCES "ad_campaigns" ("id"),
    CONSTRAINT "ad_admin_events_fk_placement" FOREIGN KEY ("placement") REFERENCES "ad_placements" ("code"),
    CONSTRAINT "ad_admin_events_fk_actor" FOREIGN KEY ("actor_id") REFERENCES "users" ("id")
);
CREATE INDEX "ad_admin_events_ix_campaign" ON "ad_admin_events" ("campaign_id","created_at" DESC);
