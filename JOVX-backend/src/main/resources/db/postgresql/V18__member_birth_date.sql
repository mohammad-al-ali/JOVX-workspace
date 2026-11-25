-- Account details: the birth date the member enters from the app; null until entered or after clearing.
-- The API enforces "before today, at most 120 years ago" (Damascus date). A CHECK must not depend on the
-- current date, so the database only rejects values that can never be valid.
ALTER TABLE "members" ADD COLUMN "birth_date" date DEFAULT NULL;
ALTER TABLE "members" ADD CONSTRAINT "members_chk_birth_date" CHECK ("birth_date" >= DATE '1900-01-01');
