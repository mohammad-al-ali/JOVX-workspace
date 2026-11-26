-- Support tickets: a member writes to customer service, administration answers. Subjects and message
-- bodies are personal free text: completing an account deletion removes the member's tickets entirely.

INSERT INTO permissions(id,"key",name_ar,description_ar,level,delegable_to_employee) VALUES
 (43,'support.manage','خدمة العملاء',
  'عرض محادثات خدمة العملاء مع الأعضاء والرد عليها وإغلاقها وإعادة فتحها.','ADMIN',FALSE);

-- The reply's push and inbox row carry no ticket text; members may mute its push like any other kind.
INSERT INTO notification_event_settings(kind,audience) VALUES ('SUPPORT_REPLY','MEMBER');

CREATE TABLE "support_tickets" (
    "id" char(36) NOT NULL,
    "member_account_id" char(36) NOT NULL,
    "subject" varchar(120) NOT NULL,
    "status" varchar(16) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    "updated_at" timestamp(6) NOT NULL,
    "last_message_at" timestamp(6) NOT NULL,
    "closed_at" timestamp(6) DEFAULT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "support_tickets_chk_subject" CHECK (char_length(btrim("subject")) > 0),
    CONSTRAINT "support_tickets_chk_status" CHECK ("status" IN ('WAITING_SUPPORT','WAITING_MEMBER','CLOSED')),
    CONSTRAINT "support_tickets_chk_closed" CHECK (("status" = 'CLOSED') = ("closed_at" IS NOT NULL)),
    CONSTRAINT "support_tickets_fk_member" FOREIGN KEY ("member_account_id") REFERENCES "members" ("account_id")
);
CREATE INDEX "support_tickets_ix_member" ON "support_tickets" ("member_account_id","last_message_at" DESC);
CREATE INDEX "support_tickets_ix_status" ON "support_tickets" ("status","last_message_at" DESC);
CREATE INDEX "support_tickets_ix_activity" ON "support_tickets" ("last_message_at" DESC);

CREATE TABLE "support_messages" (
    "id" char(36) NOT NULL,
    -- Orders a conversation: writers of one ticket hold its row lock, so it grows in commit order.
    "seq" bigint GENERATED ALWAYS AS IDENTITY,
    "ticket_id" char(36) NOT NULL,
    "request_id" char(36) NOT NULL,
    -- True for the message that created the ticket, so a retried creation is told apart from a reply.
    "opens_ticket" boolean NOT NULL,
    "sender_type" varchar(8) NOT NULL,
    "sender_account_id" char(36) NOT NULL,
    "body" varchar(4000) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    -- Set only for the receiving side: a sender never "reads" their own message.
    "read_by_member_at" timestamp(6) DEFAULT NULL,
    "read_by_admin_at" timestamp(6) DEFAULT NULL,
    PRIMARY KEY ("id"),
    CONSTRAINT "support_messages_uq_request" UNIQUE ("request_id"),
    CONSTRAINT "support_messages_chk_sender" CHECK ("sender_type" IN ('MEMBER','SUPPORT')),
    CONSTRAINT "support_messages_chk_opening" CHECK (NOT "opens_ticket" OR "sender_type" = 'MEMBER'),
    CONSTRAINT "support_messages_chk_body" CHECK (char_length(btrim("body")) > 0),
    CONSTRAINT "support_messages_chk_read" CHECK (
        ("sender_type" = 'MEMBER' AND "read_by_member_at" IS NULL)
        OR ("sender_type" = 'SUPPORT' AND "read_by_admin_at" IS NULL)),
    CONSTRAINT "support_messages_fk_ticket" FOREIGN KEY ("ticket_id") REFERENCES "support_tickets" ("id"),
    CONSTRAINT "support_messages_fk_sender" FOREIGN KEY ("sender_account_id") REFERENCES "users" ("id")
);
CREATE INDEX "support_messages_ix_ticket" ON "support_messages" ("ticket_id","seq" DESC);
-- The hourly limit on a member's messages.
CREATE INDEX "support_messages_ix_member_sender" ON "support_messages" ("sender_account_id","created_at")
    WHERE "sender_type" = 'MEMBER';
