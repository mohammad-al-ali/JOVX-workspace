package com.jovx.api.security.api;

import io.swagger.v3.oas.annotations.media.Schema;

/**
 * A recovery code at the only moment it exists in clear text: the answer that issues it. The server keeps a
 * hash, so it can never be shown again. {@code toString} never contains it.
 */
public record IssuedRecoveryCode(
    @Schema(requiredMode = Schema.RequiredMode.REQUIRED, pattern = "^RC-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$",
        description = "Shown once; the server cannot return it again.")
    String recoveryCode) {
    @Override public String toString() { return "IssuedRecoveryCode[redacted]"; }
}
