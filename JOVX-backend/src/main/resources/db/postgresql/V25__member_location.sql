-- The member's saved location (owner decisions 2026-11-26): taken from the phone only when the member asks
-- and consents. One row per member holding the latest position; a save replaces it and there is no history,
-- here or in any audit table. No response returns a position: the member sees when it was saved, and
-- administration reads aggregated counts only. Completing an account deletion, or the member withdrawing
-- consent, removes the position.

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

-- When the member last withdrew consent, without any position: a save captured before that time cannot
-- bring the position back. Removed with the account.
CREATE TABLE "member_location_withdrawals" (
    "member_account_id" char(36) NOT NULL,
    "withdrawn_at" timestamp(6) NOT NULL,
    PRIMARY KEY ("member_account_id"),
    CONSTRAINT "member_location_withdrawals_fk_member"
        FOREIGN KEY ("member_account_id") REFERENCES "members" ("account_id")
);

-- Administration's report, taken at most once per Damascus day and kept only as published: small areas
-- already left out and every count already rounded down. No member is referred to. Taking a new report
-- removes the one before it.
CREATE TABLE "member_location_reports" (
    "report_date" date NOT NULL,
    "generated_at" timestamp(6) NOT NULL,
    "suppressed_member_count" integer NOT NULL,
    PRIMARY KEY ("report_date"),
    CONSTRAINT "member_location_reports_chk_suppressed"
        CHECK ("suppressed_member_count" >= 0 AND mod("suppressed_member_count", 5) = 0)
);

CREATE TABLE "member_location_report_cells" (
    "report_date" date NOT NULL,
    "latitude_index" integer NOT NULL,
    "longitude_index" integer NOT NULL,
    "member_count" integer NOT NULL,
    PRIMARY KEY ("report_date", "latitude_index", "longitude_index"),
    CONSTRAINT "member_location_report_cells_chk_area"
        CHECK ("latitude_index" BETWEEN -900 AND 899 AND "longitude_index" BETWEEN -1800 AND 1799),
    CONSTRAINT "member_location_report_cells_chk_count"
        CHECK ("member_count" >= 5 AND mod("member_count", 5) = 0),
    CONSTRAINT "member_location_report_cells_fk_report"
        FOREIGN KEY ("report_date") REFERENCES "member_location_reports" ("report_date") ON DELETE CASCADE
);
