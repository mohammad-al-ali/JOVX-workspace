package com.jovx.api.accountdeletion.model;

import java.time.Instant;
import java.util.Locale;
import java.util.UUID;

public final class AccountDeletionModels {
  private AccountDeletionModels() {}

  /** PENDING → PROCESSING → COMPLETED; PENDING → CANCELLED; PENDING or PROCESSING → FAILED. */
  public enum Status {
    PENDING, PROCESSING, COMPLETED, CANCELLED, FAILED;

    /** An open request blocks a new one. */
    public boolean open() {
      return this == PENDING || this == PROCESSING;
    }
  }

  /** ADMIN: staff deleted the member without a request of theirs. */
  public enum Source { APP, WEB, ADMIN }

  /** Machine codes only, so no personal text can be stored with a request. */
  public static final String ERROR_CODE_PATTERN = "[A-Z][A-Z0-9_]{0,63}";

  /** {@code handledBy} is the administrator of the latest decision. */
  public record DeletionRequest(
      UUID id, String requestRef, UUID member, Status status, Source source, Instant requestedAt,
      Instant updatedAt, UUID handledBy, Instant completedAt, String errorCode) {

    public static DeletionRequest pending(UUID id, String ref, UUID member, Source source, Instant now) {
      return new DeletionRequest(id, ref, member, Status.PENDING, source, now, now, null, null, null);
    }

    public DeletionRequest cancelled(Instant now) {
      require(status == Status.PENDING);
      return new DeletionRequest(id, requestRef, member, Status.CANCELLED, source, requestedAt, now, handledBy, null, null);
    }

    public DeletionRequest processing(UUID by, Instant now) {
      require(status == Status.PENDING);
      return new DeletionRequest(id, requestRef, member, Status.PROCESSING, source, requestedAt, now, by, null, null);
    }

    public DeletionRequest completed(UUID by, Instant now) {
      require(status == Status.PROCESSING);
      return new DeletionRequest(id, requestRef, member, Status.COMPLETED, source, requestedAt, now, by, now, null);
    }

    public DeletionRequest failed(UUID by, String code, Instant now) {
      require(status.open() && code != null && code.matches(ERROR_CODE_PATTERN));
      return new DeletionRequest(id, requestRef, member, Status.FAILED, source, requestedAt, now, by, null, code);
    }

    private static void require(boolean allowed) {
      if (!allowed) throw new IllegalStateException("Transition not allowed");
    }
  }

  public static String requestRef(long sequence) {
    // Locale.ROOT: an Arabic default locale would print Arabic-Indic digits.
    return String.format(Locale.ROOT, "DEL-%06d", sequence);
  }
}
