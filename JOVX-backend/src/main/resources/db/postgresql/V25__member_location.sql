-- The member's saved location (owner decisions 2026-11-26): taken from the phone only when the member asks
-- and consents. One row per member holding the latest position; a save replaces it and there is no history,
-- here or in any audit table. Administration reads aggregated counts only. Completing an account deletion,
-- or the member withdrawing consent, removes the row.

INSERT INTO permissions(id,"key",name_ar,description_ar,level,delegable_to_employee) VALUES
 (44,'member.location.report','إحصاءات مواقع الأعضاء',
  'عرض أعداد الأعضاء حسب المنطقة التقريبية دون أي موقع أو اسم أو رقم لعضو بعينه.','ADMIN',FALSE);

-- Four decimals of a degree (about 11 metres) match what a phone measures; nothing finer is kept.
CREATE TABLE "member_locations" (
    "member_account_id" char(36) NOT NULL,
    "latitude" numeric(6,4) NOT NULL,
    "longitude" numeric(7,4) NOT NULL,
    "accuracy_meters" integer NOT NULL,
    "captured_at" timestamp(6) NOT NULL,
    "saved_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("member_account_id"),
    CONSTRAINT "member_locations_chk_latitude" CHECK ("latitude" BETWEEN -90 AND 90),
    CONSTRAINT "member_locations_chk_longitude" CHECK ("longitude" BETWEEN -180 AND 180),
    CONSTRAINT "member_locations_chk_accuracy" CHECK ("accuracy_meters" BETWEEN 1 AND 10000),
    CONSTRAINT "member_locations_fk_member" FOREIGN KEY ("member_account_id") REFERENCES "members" ("account_id")
);
