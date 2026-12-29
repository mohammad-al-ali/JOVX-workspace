-- PENDING: not applied and not seen by Flyway until the owner renames this file to V50__account_languages.sql.
-- The language each account chose in the app: its notifications are written in it. No row means Arabic.
SET LOCAL lock_timeout = '5s';

CREATE TABLE "account_languages" (
    "account_id" char(36) NOT NULL,
    "language" varchar(8) NOT NULL,
    "updated_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("account_id"),
    CONSTRAINT "account_languages_chk_language" CHECK ("language" IN ('ar','en','ku')),
    CONSTRAINT "account_languages_fk_account" FOREIGN KEY ("account_id") REFERENCES "users" ("id")
);
