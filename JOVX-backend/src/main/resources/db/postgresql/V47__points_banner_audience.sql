-- Who sees the points banner (owner decision 2026-12-25): everyone, only card holders, or only family members.
-- Switching the banner off for everyone stays "enabled". The stored banner keeps showing to everyone until
-- administration chooses otherwise. Additive only: the code deployed before this migration neither reads nor writes
-- the column, and its saves leave it unchanged.

-- Same reasoning as V31/V32/V34: never queue behind a long transaction, give up after 5 s (Flyway runs this file in
-- one transaction, so a timeout rolls everything back and the migration can simply be run again).
SET LOCAL lock_timeout = '5s';

ALTER TABLE "points_banner" ADD COLUMN "audience" varchar(16) NOT NULL DEFAULT 'ALL';
ALTER TABLE "points_banner" ADD CONSTRAINT "points_banner_chk_audience" CHECK ("audience" IN ('ALL','HOLDER','FAMILY'));
