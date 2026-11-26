-- Member recovery code (owner decision: full cycle). A member who forgot the PIN resets it with a code
-- shown once at the card claim or at a rotation. Existing members have no row until they rotate.
--
-- The primary key allows one active code per member; replacing the row retires the previous code. Only a
-- bcrypt hash is stored. The failure counter belongs to recovery alone: it is separate from
-- users.failed_pin_attempts so that guessing here never locks the PIN login.
CREATE TABLE "identity_recovery_codes" (
    "account_id" char(36) NOT NULL,
    "code_hash" varchar(255) NOT NULL,
    "created_at" timestamp(6) NOT NULL,
    "failed_attempts" integer NOT NULL DEFAULT 0,
    "locked_until" timestamp(6) DEFAULT NULL,
    PRIMARY KEY ("account_id"),
    CONSTRAINT "identity_recovery_codes_chk_hash" CHECK ("code_hash" LIKE '{bcrypt}%'),
    CONSTRAINT "identity_recovery_codes_chk_attempts" CHECK ("failed_attempts" >= 0),
    CONSTRAINT "identity_recovery_codes_fk_account" FOREIGN KEY ("account_id") REFERENCES "users" ("id")
);
