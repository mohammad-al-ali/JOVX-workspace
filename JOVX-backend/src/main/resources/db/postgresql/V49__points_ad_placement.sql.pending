-- The points page and the points store become a fourth ad place (owner, 2026-12-27). It takes over from the
-- separate points banner, whose tables (V45, V47) stay as they are.
-- Who sees the place (owner, 2026-12-27) is carried over from that banner (V47): ALL (holders and family), HOLDER
-- or FAMILY. Only the points place may narrow it: the other places are public.
SET LOCAL lock_timeout = '5s';
ALTER TABLE "ad_placements" DROP CONSTRAINT "ad_placements_chk_code";
ALTER TABLE "ad_placements" ADD CONSTRAINT "ad_placements_chk_code"
  CHECK ("code" IN ('HOME_TOP','PARTNERS_LIST','STORE_TOP','POINTS_TOP'));
ALTER TABLE "ad_placements" ADD COLUMN "audience" varchar(16) NOT NULL DEFAULT 'ALL';
ALTER TABLE "ad_placements" ADD CONSTRAINT "ad_placements_chk_audience"
  CHECK ("audience" IN ('ALL','HOLDER','FAMILY') AND ("code" = 'POINTS_TOP' OR "audience" = 'ALL'));
INSERT INTO "ad_placements"("code","enabled","audience","updated_at") VALUES
 ('POINTS_TOP',TRUE,COALESCE((SELECT "audience" FROM "points_banner" WHERE "id" = 1),'ALL'),
  (CURRENT_TIMESTAMP AT TIME ZONE 'UTC'));
