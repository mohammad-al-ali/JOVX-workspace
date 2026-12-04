-- Indexes for the daily removal of ended sign-ins (SessionCleanup, owner decisions 2026-12-03): sessions that reached
-- their end or were withdrawn more than 30 days ago are deleted with their refresh tokens. Refresh tokens are found
-- through the existing "identity_refresh_tokens_session_id" index, so they need nothing new.
-- Additive only: the deployed code does not depend on these indexes, and the cleanup runs (more slowly) without them.

-- CREATE INDEX blocks writes to the table while it builds; behind a long transaction it would wait while logins and
-- refreshes queue behind it, so give up after 5 s. Flyway runs this file in one transaction: a timeout rolls it all
-- back and it can simply be run again.
SET LOCAL lock_timeout = '5s';

CREATE INDEX "identity_sessions_ix_expires" ON "identity_sessions" ("expires_at");
-- Only withdrawn sessions carry "revoked_at"; the active one of each account does not.
CREATE INDEX "identity_sessions_ix_revoked" ON "identity_sessions" ("revoked_at") WHERE "revoked_at" IS NOT NULL;
