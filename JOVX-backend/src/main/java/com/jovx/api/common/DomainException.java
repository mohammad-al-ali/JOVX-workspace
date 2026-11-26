package com.jovx.api.common;

/**
 * A business-rule failure raised by any module's service layer.
 *
 * <p>Services describe WHAT went wrong ({@link Kind} plus a stable machine code such as
 * {@code PARTNER_NOT_FOUND}); the web layer alone decides the HTTP status. This keeps business
 * code free of Spring Web types (Dependency Inversion) and reusable from non-HTTP callers.
 */
public final class DomainException extends RuntimeException {
  /** The category of failure; the web adapter maps each kind to one HTTP status. */
  public enum Kind {
    /** Input breaks a business rule or format (HTTP 400). */
    INVALID,
    /** The actor may not perform this action (HTTP 403). */
    FORBIDDEN,
    /** The target does not exist or is outside the actor's scope (HTTP 404). */
    NOT_FOUND,
    /** The current state forbids the change (HTTP 409). */
    CONFLICT,
    /** The actor must wait before trying again (HTTP 429 with Retry-After). */
    RATE_LIMITED,
    /** A required external source answered badly (HTTP 502). */
    UPSTREAM_FAILED,
    /** A required dependency is not configured or not reachable (HTTP 503). */
    UNAVAILABLE
  }

  private final Kind kind;
  private final String code;
  private final long retryAfterSeconds;

  public DomainException(Kind kind, String code) {
    this(kind, code, 0);
  }

  private DomainException(Kind kind, String code, long retryAfterSeconds) {
    super(code);
    this.kind = java.util.Objects.requireNonNull(kind);
    this.code = java.util.Objects.requireNonNull(code);
    this.retryAfterSeconds = retryAfterSeconds;
  }

  public static DomainException rateLimited(String code, long retryAfterSeconds) {
    return new DomainException(Kind.RATE_LIMITED, code, retryAfterSeconds);
  }

  /** Seconds to wait before trying again; 0 when the failure says nothing about it. */
  public long retryAfterSeconds() {
    return retryAfterSeconds;
  }

  public Kind kind() {
    return kind;
  }

  public String code() {
    return code;
  }
}
