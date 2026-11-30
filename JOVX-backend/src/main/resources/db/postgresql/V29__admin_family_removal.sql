-- Administration removes a family account (owner decisions 2026-11-30): staff with member.manage see a
-- member's family accounts and may remove one, with an optional reason that stays in the audit trail next
-- to the staff actor, and the card holder is told with a notification of its own kind.

ALTER TABLE "membership_events" ADD COLUMN "reason" varchar(300) DEFAULT NULL;

INSERT INTO notification_event_settings(kind,audience) VALUES ('FAMILY_ACCOUNT_REMOVED','MEMBER');
