-- Owner decision 2026-12-16: the WhatsApp button in the member app connects to the PARTNER, not to one store. The
-- partner gets its own optional contact phone, in E.164, set by administration or by the partner itself. It is never
-- the partner's login phone, and the stores keep their own "contact_phone" (the store's phone for calls).
-- Existing partners start without a number: nothing is copied from the stores. No number, no WhatsApp button.
-- Additive only: the code deployed before this migration neither reads nor writes the column.

-- ALTER TABLE on partner_owners takes an ACCESS EXCLUSIVE lock. Behind a long transaction it would wait while every
-- query on the table queues behind it; give up after 5 s instead. Flyway runs this file in one transaction, so a
-- timeout rolls everything back and the migration can simply be run again. LOCAL: it ends with this transaction.
SET LOCAL lock_timeout = '5s';

ALTER TABLE "partner_owners" ADD COLUMN "contact_phone" varchar(16) DEFAULT NULL;
ALTER TABLE "partner_owners" ADD CONSTRAINT "partner_owners_chk_contact_phone"
  CHECK ("contact_phone" IS NULL OR "contact_phone" ~ '^\+[1-9][0-9]{1,14}$');
