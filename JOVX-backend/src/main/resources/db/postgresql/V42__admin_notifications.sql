-- Notices for the administration (owner decision 2026-12-16): four events reach the staff who handle them.
ALTER TABLE "notification_event_settings" DROP CONSTRAINT IF EXISTS "notification_event_settings_chk_audience";
ALTER TABLE "notification_event_settings" ADD CONSTRAINT "notification_event_settings_chk_audience"
  CHECK ("audience" IN ('MEMBER','PARTNER','ADMIN'));
INSERT INTO notification_event_settings(kind,audience) VALUES
 ('ADMIN_SUPPORT_MESSAGE','ADMIN'),
 ('ADMIN_PARTNER_PENDING','ADMIN'),
 ('ADMIN_DELETION_REQUESTED','ADMIN'),
 ('ADMIN_RENEWAL_REQUESTED','ADMIN')
ON CONFLICT (kind) DO NOTHING;
