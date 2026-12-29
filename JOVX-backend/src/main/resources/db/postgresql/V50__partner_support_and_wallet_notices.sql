-- Partner owners write to customer service too. Their tickets live in the same table: the owner of a ticket is an
-- account (member_account_id keeps its name), no longer necessarily a member.
ALTER TABLE "support_tickets" DROP CONSTRAINT "support_tickets_fk_member";
ALTER TABLE "support_tickets" ADD CONSTRAINT "support_tickets_fk_account"
    FOREIGN KEY ("member_account_id") REFERENCES "users" ("id");

-- The administration hears that a partner asked for a wallet top-up or to return points.
INSERT INTO notification_event_settings(kind,audience) VALUES
 ('ADMIN_TOPUP_REQUESTED','ADMIN'),
 ('ADMIN_REFUND_REQUESTED','ADMIN')
ON CONFLICT (kind) DO NOTHING;
