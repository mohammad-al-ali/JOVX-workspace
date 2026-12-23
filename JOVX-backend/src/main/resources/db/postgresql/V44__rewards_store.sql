-- The administration's points store («متجر النقاط», owner decisions 2026-12-18).
-- Administration defines products (name, optional description, one image, a price in points, the available stock,
-- a free-text pickup place, a pickup deadline in months and a PUBLISHED/HIDDEN switch). A card holder reserves one
-- piece at a time: the points and the piece leave in one transaction and the member collects it from the pickup place
-- before the deadline, where staff scan the member's code (or printed card) and confirm the delivery. A reservation
-- freezes the product's name, the points paid, the pickup text and the deadline at the moment of reserving.
-- Additive only: the code deployed before this migration neither reads nor writes any of it.

-- Only new tables, two new permission rows and five new notification kinds; nothing existing is altered. Same
-- reasoning as V31/V32/V34: never queue behind a long transaction, give up after 5 s (Flyway runs this file in one
-- transaction, so a timeout rolls everything back and the migration can simply be run again).
SET LOCAL lock_timeout = '5s';

-- ADMIN level, not delegable, granted to no role here: SUPER_ADMIN holds every permission implicitly, anyone else gets
-- these only when the owner grants them explicitly (the same shape as V34 'ads.manage').
INSERT INTO permissions(id,"key",name_ar,description_ar,level,delegable_to_employee) VALUES
 (49,'rewards.manage','إدارة متجر النقاط','إضافة منتجات متجر النقاط وتعديلها وإظهارها وإخفاؤها، وتعديل الكمية المتاحة وصورة المنتج، وعرض الحجوزات وإلغاء حجز جاهز للاستلام وإعادة نقاطه إلى العضو.','ADMIN',FALSE),
 (50,'rewards.handover','تسليم جوائز متجر النقاط','مسح رمز العضو أو بطاقته المطبوعة وتأكيد تسليم الحجوزات الجاهزة للاستلام.','ADMIN',FALSE);

-- Products. "request_id": the client's key for the creating call, so a retried creation returns the same product.
-- "points_price" > 0 and "stock" >= 0 (the quantity still available to reserve). "pickup_place" is free text.
-- "pickup_months": how many months a reservation of this product stays collectable, counted from the Damascus day of
-- the reservation (default 3). "image_key": the stored object, empty until the first upload.
CREATE TABLE "reward_products" (
    "id" char(36) NOT NULL,
    "request_id" char(36) NOT NULL,
    "name" varchar(120) NOT NULL,
    "description" varchar(1000) DEFAULT NULL,
    "image_key" varchar(200) DEFAULT NULL,
    "points_price" bigint NOT NULL,
    "stock" integer NOT NULL,
    "pickup_place" varchar(300) NOT NULL,
    "pickup_months" smallint NOT NULL DEFAULT 3,
    "visibility" varchar(9) NOT NULL,
    "created_by" char(36) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    "updated_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "reward_products_uq_request" UNIQUE ("request_id"),
    CONSTRAINT "reward_products_chk_name" CHECK (char_length(btrim("name")) > 0),
    CONSTRAINT "reward_products_chk_place" CHECK (char_length(btrim("pickup_place")) > 0),
    CONSTRAINT "reward_products_chk_price" CHECK ("points_price" > 0),
    CONSTRAINT "reward_products_chk_stock" CHECK ("stock" >= 0),
    CONSTRAINT "reward_products_chk_months" CHECK ("pickup_months" BETWEEN 1 AND 60),
    CONSTRAINT "reward_products_chk_visibility" CHECK ("visibility" IN ('PUBLISHED','HIDDEN')),
    CONSTRAINT "reward_products_fk_created_by" FOREIGN KEY ("created_by") REFERENCES "users" ("id")
);
-- What the public list reads: published products with stock.
CREATE INDEX "reward_products_ix_public" ON "reward_products" ("created_at" DESC,"id") WHERE "visibility" = 'PUBLISHED' AND "stock" > 0;
CREATE INDEX "reward_products_ix_created" ON "reward_products" ("created_at" DESC,"id");

-- A scan of the member's code or printed card at hand-over: it lets the staff who made it list that member's
-- reservations and confirm a delivery for a few minutes. Only ids, the method and times are kept.
CREATE TABLE "reward_pickup_scans" (
    "id" char(36) NOT NULL,
    "member_account_id" char(36) NOT NULL,
    "card_id" char(36) NOT NULL,
    "method" varchar(4) NOT NULL,
    "scanned_by" char(36) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    "expires_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "reward_pickup_scans_chk_method" CHECK ("method" IN ('QR','CARD')),
    CONSTRAINT "reward_pickup_scans_chk_window" CHECK ("expires_at" > "created_at"),
    CONSTRAINT "reward_pickup_scans_fk_member" FOREIGN KEY ("member_account_id") REFERENCES "users" ("id"),
    CONSTRAINT "reward_pickup_scans_fk_card" FOREIGN KEY ("card_id") REFERENCES "member_cards" ("id"),
    CONSTRAINT "reward_pickup_scans_fk_scanner" FOREIGN KEY ("scanned_by") REFERENCES "users" ("id")
);
CREATE INDEX "reward_pickup_scans_ix_member" ON "reward_pickup_scans" ("member_account_id");
CREATE INDEX "reward_pickup_scans_ix_scanner" ON "reward_pickup_scans" ("scanned_by","created_at" DESC);

-- One reservation is one piece of one product. "product_name", "points_paid", "pickup_place", "last_day" and
-- "expires_at" are frozen when the reservation is made. "last_day" is the last Damascus day to collect and
-- "expires_at" the instant that day ends (the start of the next Damascus day, UTC): from then on the reservation is
-- past its deadline. States: READY, then one of DELIVERED, EXPIRED, CANCELLED (all final).
-- "cancelled_by" empty with CANCELLED: closed by the system when the member's account was deleted.
CREATE TABLE "reward_reservations" (
    "id" char(36) NOT NULL,
    "request_id" char(36) NOT NULL,
    "member_account_id" char(36) NOT NULL,
    "product_id" char(36) NOT NULL,
    "product_name" varchar(120) NOT NULL,
    "points_paid" bigint NOT NULL,
    "pickup_place" varchar(300) NOT NULL,
    "last_day" date NOT NULL,
    "expires_at" timestamp(6) NOT NULL,
    "status" varchar(9) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    "reminder_sent_at" timestamp(6) DEFAULT NULL,
    "delivered_at" timestamp(6) DEFAULT NULL,
    "delivered_by" char(36) DEFAULT NULL,
    "delivery_method" varchar(4) DEFAULT NULL,
    "delivery_scan_id" char(36) DEFAULT NULL,
    "expired_at" timestamp(6) DEFAULT NULL,
    "cancelled_at" timestamp(6) DEFAULT NULL,
    "cancelled_by" char(36) DEFAULT NULL,
    "cancel_reason" varchar(300) DEFAULT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "reward_reservations_uq_request" UNIQUE ("request_id"),
    CONSTRAINT "reward_reservations_chk_points" CHECK ("points_paid" > 0),
    CONSTRAINT "reward_reservations_chk_status" CHECK ("status" IN ('READY','DELIVERED','EXPIRED','CANCELLED')),
    CONSTRAINT "reward_reservations_chk_method" CHECK ("delivery_method" IS NULL OR "delivery_method" IN ('QR','CARD')),
    CONSTRAINT "reward_reservations_chk_delivered" CHECK (("status" = 'DELIVERED') = ("delivered_at" IS NOT NULL)
        AND ("status" = 'DELIVERED') = ("delivered_by" IS NOT NULL)
        AND ("status" = 'DELIVERED') = ("delivery_method" IS NOT NULL)
        AND ("status" = 'DELIVERED') = ("delivery_scan_id" IS NOT NULL)),
    CONSTRAINT "reward_reservations_chk_expired" CHECK (("status" = 'EXPIRED') = ("expired_at" IS NOT NULL)),
    CONSTRAINT "reward_reservations_chk_cancelled" CHECK (("status" = 'CANCELLED') = ("cancelled_at" IS NOT NULL)),
    CONSTRAINT "reward_reservations_fk_member" FOREIGN KEY ("member_account_id") REFERENCES "users" ("id"),
    CONSTRAINT "reward_reservations_fk_product" FOREIGN KEY ("product_id") REFERENCES "reward_products" ("id"),
    CONSTRAINT "reward_reservations_fk_delivered_by" FOREIGN KEY ("delivered_by") REFERENCES "users" ("id"),
    CONSTRAINT "reward_reservations_fk_scan" FOREIGN KEY ("delivery_scan_id") REFERENCES "reward_pickup_scans" ("id"),
    CONSTRAINT "reward_reservations_fk_cancelled_by" FOREIGN KEY ("cancelled_by") REFERENCES "users" ("id")
);
CREATE INDEX "reward_reservations_ix_member" ON "reward_reservations" ("member_account_id","created_at" DESC,"id");
CREATE INDEX "reward_reservations_ix_product" ON "reward_reservations" ("product_id","created_at" DESC);
CREATE INDEX "reward_reservations_ix_created" ON "reward_reservations" ("created_at" DESC,"id");
-- The expiry job and the reminder job read only reservations that are still READY.
CREATE INDEX "reward_reservations_ix_ready_expiry" ON "reward_reservations" ("expires_at") WHERE "status" = 'READY';

-- Every administration change. "product_id" or "reservation_id" names what changed; "detail" is a short machine
-- text such as the old and new stock ("5>8"), never a member's data.
CREATE TABLE "reward_admin_events" (
    "id" char(36) NOT NULL,
    "product_id" char(36) DEFAULT NULL,
    "reservation_id" char(36) DEFAULT NULL,
    "actor_id" char(36) NOT NULL,
    "action" varchar(32) NOT NULL,
    "detail" varchar(100) DEFAULT NULL,
    "created_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "reward_admin_events_chk_target" CHECK ("product_id" IS NOT NULL OR "reservation_id" IS NOT NULL),
    CONSTRAINT "reward_admin_events_fk_product" FOREIGN KEY ("product_id") REFERENCES "reward_products" ("id"),
    CONSTRAINT "reward_admin_events_fk_reservation" FOREIGN KEY ("reservation_id") REFERENCES "reward_reservations" ("id"),
    CONSTRAINT "reward_admin_events_fk_actor" FOREIGN KEY ("actor_id") REFERENCES "users" ("id")
);
CREATE INDEX "reward_admin_events_ix_product" ON "reward_admin_events" ("product_id","created_at" DESC);
CREATE INDEX "reward_admin_events_ix_reservation" ON "reward_admin_events" ("reservation_id","created_at" DESC);

-- Member notices of the points store. Switchable by SUPER_ADMIN like every kind.
INSERT INTO notification_event_settings(kind,audience) VALUES
 ('REWARD_RESERVED','MEMBER'),
 ('REWARD_REMINDER','MEMBER'),
 ('REWARD_EXPIRED','MEMBER'),
 ('REWARD_DELIVERED','MEMBER'),
 ('REWARD_CANCELLED','MEMBER')
ON CONFLICT (kind) DO NOTHING;
