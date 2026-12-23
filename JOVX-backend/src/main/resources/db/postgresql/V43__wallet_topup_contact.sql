-- Owner decision 2026-12-20: a partner asks for a wallet top-up in the app, and the app opens WhatsApp on the one number
-- the administration sets here, with a ready message. The payment happens outside the system and the administration
-- tops the wallet up itself. Without a number the partner app hides the WhatsApp step.
-- One row only. Additive: code deployed before this migration never reads the table.
CREATE TABLE "wallet_topup_contact" (
    "id" smallint NOT NULL DEFAULT 1,
    "whatsapp_phone" varchar(16) DEFAULT NULL,
    "updated_at" timestamp(6) DEFAULT NULL,
    "updated_by" char(36) DEFAULT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "wallet_topup_contact_chk_single" CHECK ("id" = 1),
    CONSTRAINT "wallet_topup_contact_chk_phone" CHECK ("whatsapp_phone" IS NULL OR "whatsapp_phone" ~ '^\+[1-9][0-9]{1,14}$'),
    CONSTRAINT "wallet_topup_contact_fk_user" FOREIGN KEY ("updated_by") REFERENCES "users" ("id")
);

INSERT INTO "wallet_topup_contact"("id") VALUES (1);
