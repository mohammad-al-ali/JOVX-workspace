package com.jovx.api.common;

/**
 * The single JSON error body returned by every failing API call.
 *
 * <p>{@code code} is a stable machine-readable identifier (for example {@code PARTNER_NOT_FOUND});
 * clients map it to a localized message. {@code status} repeats the HTTP status for convenience.
 * Rate-limited responses additionally carry a {@code Retry-After} header.
 */
public record ApiError(String code, int status) {
}
