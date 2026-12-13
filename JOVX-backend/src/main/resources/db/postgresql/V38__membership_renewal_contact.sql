-- Owner decision 2026-12-13: a member renews with a staff member over WhatsApp. The renewal button opens WhatsApp
-- with a ready message to the one staff number SUPER_ADMIN sets here; without a number the button is hidden.
-- One row only. Additive: code deployed before this migration never reads the table.
CREATE TABLE "membership_renewal_contact" (
    "id" smallint NOT NULL DEFAULT 1,
    "whatsapp_phone" varchar(16) DEFAULT NULL,
    "updated_at" timestamp(6) DEFAULT NULL,
    "updated_by" char(36) DEFAULT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "membership_renewal_contact_chk_single" CHECK ("id" = 1),
    CONSTRAINT "membership_renewal_contact_chk_phone" CHECK ("whatsapp_phone" IS NULL OR "whatsapp_phone" ~ '^\+[1-9][0-9]{1,14}$'),
    CONSTRAINT "membership_renewal_contact_fk_user" FOREIGN KEY ("updated_by") REFERENCES "users" ("id")
);

INSERT INTO "membership_renewal_contact"("id") VALUES (1);
