package com.jovx.api.accountdeletion.dto;

import com.jovx.api.accountdeletion.model.AccountDeletionModels;
import com.jovx.api.accountdeletion.model.AccountDeletionModels.DeletionRequest;
import com.jovx.api.accountdeletion.model.AccountDeletionModels.Source;
import com.jovx.api.accountdeletion.model.AccountDeletionModels.Status;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.*;
import java.time.Instant;
import java.util.UUID;

public final class AccountDeletionDtos {
  private AccountDeletionDtos() {}

  /** {@code source} defaults to APP. */
  public record CreateDeletionRequest(
      @NotNull @Pattern(regexp = "[0-9]{6}") String currentPin, Source source) {
    @Override
    public String toString() {
      return "CreateDeletionRequest[redacted]";
    }
  }

  @Schema(requiredProperties = {
      "id", "requestRef", "status", "source", "requestedAt", "updatedAt", "completedAt", "errorCode"})
  public record DeletionRequestView(
      UUID id,
      String requestRef,
      Status status,
      Source source,
      Instant requestedAt,
      Instant updatedAt,
      @Schema(types = {"string", "null"}, format = "date-time") Instant completedAt,
      @Schema(types = {"string", "null"}) String errorCode) {

    public static DeletionRequestView of(DeletionRequest r) {
      return new DeletionRequestView(r.id(), r.requestRef(), r.status(), r.source(), r.requestedAt(), r.updatedAt(),
          r.completedAt(), r.errorCode());
    }
  }

  /** {@code request} is the member's latest request, or null when there was never one. */
  @Schema(requiredProperties = {"request"})
  public record DeletionStatusView(DeletionRequestView request) {}

  /**
   * A request as administration sees it. The member fields are all null once the account is deleted:
   * on the completed request and on any earlier request of the same account.
   */
  @Schema(requiredProperties = {
      "id", "requestRef", "status", "source", "requestedAt", "updatedAt", "completedAt", "errorCode",
      "memberId", "memberNumber", "memberName", "memberPhone"})
  public record AdminDeletionView(
      UUID id,
      String requestRef,
      Status status,
      Source source,
      Instant requestedAt,
      Instant updatedAt,
      @Schema(types = {"string", "null"}, format = "date-time") Instant completedAt,
      @Schema(types = {"string", "null"}) String errorCode,
      @Schema(types = {"string", "null"}, format = "uuid") UUID memberId,
      @Schema(types = {"string", "null"}) String memberNumber,
      @Schema(types = {"string", "null"}) String memberName,
      @Schema(types = {"string", "null"}) String memberPhone) {
    @Override
    public String toString() {
      return "AdminDeletionView[id=" + id + ", status=" + status + ", redacted]";
    }
  }

  public record FailDeletionRequest(
      @NotNull @Pattern(regexp = AccountDeletionModels.ERROR_CODE_PATTERN) String errorCode) {}
}
