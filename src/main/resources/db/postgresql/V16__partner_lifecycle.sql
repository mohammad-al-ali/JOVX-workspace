-- Partner lifecycle and administration over partner employees (decisions 37, 38; user answers 2026-11-22).
-- SUSPENDED blocks login and sales for the partner and its employees and freezes the wallet; ACTIVE
-- restores everything. TERMINATED is final, SUPER_ADMIN only, and keeps every record (the wallet
-- balance stays frozen as history). Administration may suspend a partner employee; only
-- administration lifts that suspension.

INSERT INTO permissions(id,"key",name_ar,description_ar,level,delegable_to_employee) VALUES
 (40,'partner.suspend','إيقاف الشركاء','إيقاف شريك مؤقتًا وإعادة تفعيله، وإيقاف موظفي الشركاء.','ADMIN',FALSE);

ALTER TABLE "partner_owners" DROP CONSTRAINT "partner_owners_chk_2";
ALTER TABLE "partner_owners" ADD CONSTRAINT "partner_owners_chk_status"
  CHECK ("status" IN ('PENDING','ACTIVE','SUSPENDED','TERMINATED'));
ALTER TABLE "partner_owners" ADD COLUMN "status_reason" varchar(300) DEFAULT NULL;
ALTER TABLE "partner_owners" ADD COLUMN "status_changed_at" timestamp(6) DEFAULT NULL;
ALTER TABLE "partner_owners" ADD COLUMN "status_changed_by" char(36) DEFAULT NULL;
ALTER TABLE "partner_owners" ADD CONSTRAINT "partner_owners_fk_status_changed_by"
  FOREIGN KEY ("status_changed_by") REFERENCES "users" ("id");

ALTER TABLE "partner_employees" ADD COLUMN "admin_suspended_at" timestamp(6) DEFAULT NULL;
ALTER TABLE "partner_employees" ADD COLUMN "admin_suspended_by" char(36) DEFAULT NULL;
ALTER TABLE "partner_employees" ADD COLUMN "admin_suspension_reason" varchar(300) DEFAULT NULL;
ALTER TABLE "partner_employees" ADD CONSTRAINT "partner_employees_fk_admin_suspended_by"
  FOREIGN KEY ("admin_suspended_by") REFERENCES "users" ("id");
