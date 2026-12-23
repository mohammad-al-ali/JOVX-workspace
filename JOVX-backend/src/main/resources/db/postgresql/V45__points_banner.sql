-- The promo banner of the member app's points page and points store page (owner decisions 2026-12-20).
-- ONE banner written by administration: an image, a title (up to 60 characters) and one line of text (up to 140).
-- There is no link: the member app shows its own fixed WhatsApp button to family members. When the banner is off, or
-- not yet written, the member app hides the place. Additive only: the code deployed before this migration neither
-- reads nor writes any of it, and no permission is added (the banner is managed with the existing 'ads.manage').

-- Only new tables; nothing existing is altered. Same reasoning as V31/V32/V34: never queue behind a long transaction,
-- give up after 5 s (Flyway runs this file in one transaction, so a timeout rolls everything back and the migration
-- can simply be run again).
SET LOCAL lock_timeout = '5s';

-- Exactly one row: "id" is fixed to 1 by a check, so a second banner cannot exist. "image_key" is the stored object
-- (empty until the first upload). An enabled banner always has a title and a text.
CREATE TABLE "points_banner" (
    "id" smallint NOT NULL,
    "title" varchar(60) NOT NULL DEFAULT '',
    "body" varchar(140) NOT NULL DEFAULT '',
    "image_key" varchar(200) DEFAULT NULL,
    "enabled" boolean NOT NULL DEFAULT FALSE,
    "updated_at" timestamp(6) NOT NULL,
    "updated_by" char(36) DEFAULT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "points_banner_chk_single" CHECK ("id" = 1),
    CONSTRAINT "points_banner_chk_complete" CHECK (NOT "enabled" OR (char_length(btrim("title")) > 0 AND char_length(btrim("body")) > 0)),
    CONSTRAINT "points_banner_fk_updated_by" FOREIGN KEY ("updated_by") REFERENCES "users" ("id")
);
INSERT INTO "points_banner"("id","updated_at") VALUES (1,(CURRENT_TIMESTAMP AT TIME ZONE 'UTC'));

-- Every administration change: who and when. No content is copied here.
CREATE TABLE "points_banner_events" (
    "id" char(36) NOT NULL,
    "actor_id" char(36) NOT NULL,
    "action" varchar(32) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "points_banner_events_fk_actor" FOREIGN KEY ("actor_id") REFERENCES "users" ("id")
);
CREATE INDEX "points_banner_events_ix_created" ON "points_banner_events" ("created_at" DESC);
