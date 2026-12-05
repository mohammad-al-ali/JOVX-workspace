-- Store categories managed by administration (owner decisions 2026-12-04). A category gets a display order, a hidden
-- switch and an optional icon. Hidden categories are left out of the member app's categories list, but their stores
-- stay in the stores list and in search. A category that has stores is never deleted; only an empty one can be.
-- Every administration change is recorded in "category_admin_events".
-- The code deployed before this migration keeps working: it reads only "id" and "name", and its insert (id, name)
-- gets the defaults below (visible, no icon, after the last category).

-- ALTER TABLE takes an exclusive lock on "categories", which every store read joins. Behind a long transaction it
-- would wait while those reads queue behind it; give up after 5 s instead. Flyway runs this file in one transaction,
-- so a timeout rolls everything back and the migration can simply be run again.
SET LOCAL lock_timeout = '5s';

-- "sort_order": display order, smallest first, ties by id. Existing categories are numbered 10, 20, 30... by name
-- (Arabic normalized, code point order, which follows the Arabic alphabet). A new category takes
-- 10 x the next value of "categories_sort_seq", so it always lands after the last one: the sequence starts above the
-- current count and a reorder renumbers 10..10n with n never above the number of values drawn.
-- "hidden": left out of the public categories list only.
-- "icon_key": the stored picture, empty until the first upload.
-- "request_id": the client's key for the creating call, so a retried creation returns the same category. Empty for
-- categories made before this migration or through POST /api/v1/reference-data/categories.
CREATE SEQUENCE "categories_sort_seq" AS integer;
ALTER TABLE "categories"
    ADD COLUMN "sort_order" integer,
    ADD COLUMN "hidden" boolean NOT NULL DEFAULT FALSE,
    ADD COLUMN "icon_key" varchar(200) DEFAULT NULL,
    ADD COLUMN "request_id" char(36) DEFAULT NULL;
UPDATE "categories" k SET "sort_order" = n.position * 10
    FROM (SELECT "id", row_number() OVER (ORDER BY jovx_ar_norm("name") COLLATE "C", "name" COLLATE "C", "id") AS position
          FROM "categories") n
    WHERE n."id" = k."id";
SELECT setval('categories_sort_seq', (SELECT COUNT(*) FROM "categories") + 1, false);
ALTER TABLE "categories"
    ALTER COLUMN "sort_order" SET DEFAULT (nextval('categories_sort_seq') * 10),
    ALTER COLUMN "sort_order" SET NOT NULL,
    ADD CONSTRAINT "categories_chk_sort" CHECK ("sort_order" > 0),
    ADD CONSTRAINT "categories_uq_request" UNIQUE ("request_id");
ALTER SEQUENCE "categories_sort_seq" OWNED BY "categories"."sort_order";
CREATE INDEX "categories_ix_order" ON "categories" ("sort_order","id");

-- Every administration change. No foreign key to "categories": a deleted category keeps its history.
-- "category_id" and "name" (the name after the change) are empty only for CATEGORIES_REORDERED, which concerns them
-- all; "previous_name" is set only for CATEGORY_RENAMED.
CREATE TABLE "category_admin_events" (
    "id" char(36) NOT NULL,
    "category_id" char(36) DEFAULT NULL,
    "name" varchar(200) DEFAULT NULL,
    "previous_name" varchar(200) DEFAULT NULL,
    "actor_id" char(36) NOT NULL,
    "action" varchar(32) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "category_admin_events_chk_action" CHECK ("action" IN ('CATEGORY_CREATED','CATEGORY_RENAMED',
        'CATEGORY_ICON_CHANGED','CATEGORY_HIDDEN','CATEGORY_SHOWN','CATEGORIES_REORDERED','CATEGORY_DELETED')),
    CONSTRAINT "category_admin_events_chk_target" CHECK (("action" = 'CATEGORIES_REORDERED')
        = ("category_id" IS NULL AND "name" IS NULL)),
    CONSTRAINT "category_admin_events_chk_previous" CHECK (("action" = 'CATEGORY_RENAMED') = ("previous_name" IS NOT NULL)),
    CONSTRAINT "category_admin_events_fk_actor" FOREIGN KEY ("actor_id") REFERENCES "users" ("id")
);
CREATE INDEX "category_admin_events_ix_category" ON "category_admin_events" ("category_id","created_at" DESC);
CREATE INDEX "category_admin_events_ix_created" ON "category_admin_events" ("created_at" DESC);
