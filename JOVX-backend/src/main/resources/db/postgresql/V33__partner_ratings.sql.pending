-- Partner ratings (owner decisions 2026-12-04). A member or family account gives a partner (all its stores) 1 to 5
-- stars, one rating per account and partner, which it may change but not delete. There is no free text: a reason from
-- a list administration manages is required for 3 stars or fewer and optional for 4 or 5. A rating is public at once,
-- with the rater's name; administration may hide it (with a reason) and show it again. Completing an account deletion
-- or closing a family account removes that account's ratings.
-- Additive only: the code deployed before this migration neither reads nor writes any of it.

-- CREATE INDEX and the foreign keys to partner_owners and users take locks on those tables. Behind a long transaction
-- they would wait while every query on them queues behind; give up after 5 s instead. Flyway runs this file in one
-- transaction, so a timeout rolls everything back and the migration can simply be run again.
SET LOCAL lock_timeout = '5s';

INSERT INTO permissions(id,"key",name_ar,description_ar,level,delegable_to_employee) VALUES
 (46,'partner.rating.manage','إدارة تقييمات الشركاء',
  'إخفاء تقييمات الأعضاء للشركاء وإعادة إظهارها، وإدارة قائمة أسباب التقييم.','ADMIN',FALSE);

-- The partner owner hears about a new rating and about changed stars (not about a changed reason). No rater name.
INSERT INTO notification_event_settings(kind,audience) VALUES ('PARTNER_RATED','PARTNER');

-- Reasons are switched off, never deleted: ratings keep showing the label of a reason that is no longer offered.
CREATE TABLE "partner_rating_reasons" (
    "id" char(36) NOT NULL,
    "label" varchar(60) NOT NULL,
    "active" boolean NOT NULL DEFAULT TRUE,
    -- Display order, smallest first; ties by id.
    "sort_order" integer NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    "updated_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "partner_rating_reasons_uq_label" UNIQUE ("label"),
    CONSTRAINT "partner_rating_reasons_chk_label" CHECK (char_length(btrim("label")) > 0),
    CONSTRAINT "partner_rating_reasons_chk_sort" CHECK ("sort_order" BETWEEN 0 AND 10000)
);
-- Fixed ids, so every environment shares them.
INSERT INTO partner_rating_reasons("id","label","sort_order","created_at","updated_at") VALUES
 ('244e4bdd-9c28-43ee-97c9-14dc6a7652e1','سوء الخدمة',10,now() AT TIME ZONE 'UTC',now() AT TIME ZONE 'UTC'),
 ('0df7cf41-3f7f-41a9-92a2-9a5c7d55a17e','لم يُطبَّق الخصم',20,now() AT TIME ZONE 'UTC',now() AT TIME ZONE 'UTC'),
 ('d96385be-b958-46db-9e86-d06c58724ee8','الأسعار مرتفعة',30,now() AT TIME ZONE 'UTC',now() AT TIME ZONE 'UTC'),
 ('609b878b-3acd-41f1-a99f-d9e2793dd264','جودة المنتج',40,now() AT TIME ZONE 'UTC',now() AT TIME ZONE 'UTC'),
 ('278853f2-d981-4407-8fe3-bee33f32f364','النظافة',50,now() AT TIME ZONE 'UTC',now() AT TIME ZONE 'UTC'),
 ('a720e375-8fd7-4433-b490-160d8c5c01c2','طول الانتظار',60,now() AT TIME ZONE 'UTC',now() AT TIME ZONE 'UTC'),
 ('2b75d349-0740-4367-8693-af5601a0272f','أخرى',70,now() AT TIME ZONE 'UTC',now() AT TIME ZONE 'UTC');

CREATE TABLE "partner_ratings" (
    "id" char(36) NOT NULL,
    "partner_id" char(36) NOT NULL,
    -- The MEMBER or FAMILY_MEMBER account that rated; each family account rates on its own.
    "account_id" char(36) NOT NULL,
    "stars" smallint NOT NULL,
    "reason_id" char(36) DEFAULT NULL,
    "status" varchar(8) NOT NULL,
    -- Set while administration hides the rating; a member's edit keeps it hidden.
    "hidden_reason" varchar(200) DEFAULT NULL,
    "hidden_by" char(36) DEFAULT NULL,
    "hidden_at" timestamp(6) DEFAULT NULL,
    "created_at" timestamp(6) NOT NULL,
    -- The member's latest change of stars or reason; administration's hide and restore do not touch it.
    "updated_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "partner_ratings_uq_rater" UNIQUE ("partner_id","account_id"),
    CONSTRAINT "partner_ratings_chk_stars" CHECK ("stars" BETWEEN 1 AND 5),
    CONSTRAINT "partner_ratings_chk_reason" CHECK ("stars" >= 4 OR "reason_id" IS NOT NULL),
    CONSTRAINT "partner_ratings_chk_status" CHECK ("status" IN ('VISIBLE','HIDDEN')),
    CONSTRAINT "partner_ratings_chk_hidden" CHECK (
        ("status" = 'VISIBLE' AND "hidden_reason" IS NULL AND "hidden_by" IS NULL AND "hidden_at" IS NULL)
        OR ("status" = 'HIDDEN' AND "hidden_reason" IS NOT NULL AND char_length(btrim("hidden_reason")) > 0
            AND "hidden_by" IS NOT NULL AND "hidden_at" IS NOT NULL)),
    CONSTRAINT "partner_ratings_fk_partner" FOREIGN KEY ("partner_id") REFERENCES "partner_owners" ("id"),
    CONSTRAINT "partner_ratings_fk_account" FOREIGN KEY ("account_id") REFERENCES "users" ("id"),
    CONSTRAINT "partner_ratings_fk_reason" FOREIGN KEY ("reason_id") REFERENCES "partner_rating_reasons" ("id"),
    CONSTRAINT "partner_ratings_fk_hidden_by" FOREIGN KEY ("hidden_by") REFERENCES "users" ("id")
);
-- The public list and summary of one partner: visible ratings, newest change first.
CREATE INDEX "partner_ratings_ix_public" ON "partner_ratings" ("partner_id","updated_at" DESC,"id" DESC)
    WHERE "status" = 'VISIBLE';
-- Administration's list, filtered by partner and/or status.
CREATE INDEX "partner_ratings_ix_admin_partner" ON "partner_ratings" ("partner_id","status","updated_at" DESC);
CREATE INDEX "partner_ratings_ix_admin_status" ON "partner_ratings" ("status","updated_at" DESC);
CREATE INDEX "partner_ratings_ix_updated" ON "partner_ratings" ("updated_at" DESC,"id" DESC);
-- Erasure of one account's ratings.
CREATE INDEX "partner_ratings_ix_account" ON "partner_ratings" ("account_id");

-- Every hide and restore: who, when and why (a restore has no reason). Removed with the rating by the cascade, so an
-- erasure deletes only the ratings and cannot miss a history row written by a hide running at the same moment.
CREATE TABLE "partner_rating_moderations" (
    "id" char(36) NOT NULL,
    "rating_id" char(36) NOT NULL,
    "action" varchar(8) NOT NULL,
    "reason" varchar(200) DEFAULT NULL,
    "actor_id" char(36) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "partner_rating_moderations_chk_action" CHECK ("action" IN ('HIDE','RESTORE')),
    CONSTRAINT "partner_rating_moderations_chk_reason" CHECK (("action" = 'HIDE') = ("reason" IS NOT NULL)),
    CONSTRAINT "partner_rating_moderations_fk_rating" FOREIGN KEY ("rating_id") REFERENCES "partner_ratings" ("id") ON DELETE CASCADE,
    CONSTRAINT "partner_rating_moderations_fk_actor" FOREIGN KEY ("actor_id") REFERENCES "users" ("id")
);
CREATE INDEX "partner_rating_moderations_ix_rating" ON "partner_rating_moderations" ("rating_id","created_at");
