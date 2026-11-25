-- Member picture: the object key in image storage, null while the member has none. The bytes live in the
-- store, never in the database. The CHECK keeps a member's row from pointing outside their own folder.
ALTER TABLE "members" ADD COLUMN "avatar_key" varchar(100) DEFAULT NULL;
ALTER TABLE "members" ADD CONSTRAINT "members_chk_avatar_key"
    CHECK ("avatar_key" ~ ('^avatars/' || "account_id" || '/[0-9a-f-]{36}[.]jpg$'));
