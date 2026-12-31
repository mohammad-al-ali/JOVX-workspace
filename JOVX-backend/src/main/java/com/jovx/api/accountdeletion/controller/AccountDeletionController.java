package com.jovx.api.accountdeletion.controller;

import com.jovx.api.accountdeletion.dto.AccountDeletionDtos.*;
import com.jovx.api.accountdeletion.service.DeletionAdministrationService;
import com.jovx.api.accountdeletion.service.MemberDeletionService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

@RestController
@Profile("local-postgres")
public class AccountDeletionController {
  private static final String MEMBER = "hasRole('MEMBER')";
  private static final String MANAGE = "hasRole('SUPER_ADMIN') or hasAuthority('account.deletion.manage')";
  /** The shared error schema, registered by the OpenAPI configuration. */
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private final MemberDeletionService member;
  private final DeletionAdministrationService administration;

  public AccountDeletionController(MemberDeletionService member, DeletionAdministrationService administration) {
    this.member = member;
    this.administration = administration;
  }

  @GetMapping("/api/v1/member/account-deletion")
  @PreAuthorize(MEMBER)
  @Operation(summary = "Read the signed-in member's latest account deletion request",
      description = "request is null when there was never one.")
  public DeletionStatusView accountDeletionStatus(JwtAuthenticationToken a) {
    return member.latest(id(a), sid(a));
  }

  @PostMapping("/api/v1/member/account-deletion")
  @PreAuthorize(MEMBER)
  @Operation(summary = "Ask for the signed-in member's account to be deleted",
      description = "Needs the current PIN. While a PENDING or PROCESSING request exists it is returned and nothing"
          + " new is created. source is APP (default) or WEB. 400 INVALID_REQUEST or CURRENT_PIN_INCORRECT; wrong PINs"
          + " count towards the login lockout and 423 ACCOUNT_LOCKED (with Retry-After) answers while locked.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "423", description = "ACCOUNT_LOCKED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public DeletionRequestView requestAccountDeletion(
      JwtAuthenticationToken a, @Valid @RequestBody CreateDeletionRequest body) {
    return member.request(id(a), sid(a), body);
  }

  @PostMapping("/api/v1/member/account-deletion/cancellation")
  @PreAuthorize(MEMBER)
  @Operation(summary = "Cancel the signed-in member's pending deletion request",
      description = "Only while PENDING; repeating it returns the cancelled request."
          + " 404 DELETION_REQUEST_NOT_FOUND; 409 DELETION_REQUEST_NOT_CANCELLABLE once processing has started or the"
          + " request has ended otherwise.")
  public DeletionRequestView cancelAccountDeletion(JwtAuthenticationToken a) {
    return member.cancel(id(a), sid(a));
  }

  @GetMapping("/api/v1/admin/account-deletions")
  @PreAuthorize(MANAGE)
  @Operation(summary = "List account deletion requests, newest first",
      description = "status filters by PENDING, PROCESSING, COMPLETED, CANCELLED or FAILED (otherwise 400"
          + " INVALID_REQUEST). limit is 1 to 100. The member fields are null once the account is deleted.")
  public List<AdminDeletionView> listAccountDeletions(
      JwtAuthenticationToken a,
      @RequestParam(required = false) String status,
      @RequestParam(defaultValue = "50") int limit,
      @RequestParam(defaultValue = "0") int offset) {
    return administration.list(id(a), sid(a), status, limit, offset);
  }

  @PostMapping("/api/v1/admin/account-deletions/{id}/processing")
  @PreAuthorize(MANAGE)
  @Operation(summary = "Start processing a request; the member can no longer cancel it",
      description = "Repeating it changes nothing. 404 DELETION_REQUEST_NOT_FOUND; 409 DELETION_REQUEST_CLOSED for a"
          + " completed, cancelled or failed request.")
  public AdminDeletionView startAccountDeletion(JwtAuthenticationToken a, @PathVariable UUID id) {
    return administration.startProcessing(id(a), sid(a), id);
  }

  @PostMapping("/api/v1/admin/account-deletions/{id}/completion")
  @PreAuthorize(MANAGE)
  @Operation(summary = "Delete the account for good",
      description = "Irreversible: ends every session, erases the personal data and support"
          + " tickets, releases the phone number and forfeits the points and membership. Repeating it changes nothing. 404 DELETION_REQUEST_NOT_FOUND; 409"
          + " DELETION_REQUEST_NOT_PROCESSING while PENDING, DELETION_REQUEST_CLOSED when cancelled or failed,"
          + " DELETION_TARGET_NOT_MEMBER when the account is not a member account.")
  public AdminDeletionView completeAccountDeletion(JwtAuthenticationToken a, @PathVariable UUID id) {
    return administration.complete(id(a), sid(a), id);
  }

  @PostMapping("/api/v1/admin/members/{memberId}/deletion")
  @PreAuthorize(MANAGE)
  @Operation(summary = "Delete a member for good, without a request of theirs",
      description = "Irreversible and the same as completing a deletion request: the member's open request, if any, is"
          + " completed; otherwise a completed one with source ADMIN is recorded. 404 MEMBER_NOT_FOUND, also when the"
          + " member is already deleted.")
  public AdminDeletionView deleteMember(JwtAuthenticationToken a, @PathVariable UUID memberId) {
    return administration.deleteMember(id(a), sid(a), memberId);
  }

  @PostMapping("/api/v1/admin/account-deletions/{id}/failure")
  @PreAuthorize(MANAGE)
  @Operation(summary = "Record that a request cannot be carried out; the member may ask again",
      description = "errorCode is an upper-case code such as IDENTITY_NOT_CONFIRMED. Repeating it with the same code"
          + " changes nothing. 400 INVALID_REQUEST; 404 DELETION_REQUEST_NOT_FOUND; 409 DELETION_REQUEST_CLOSED.")
  public AdminDeletionView failAccountDeletion(
      JwtAuthenticationToken a, @PathVariable UUID id, @Valid @RequestBody FailDeletionRequest body) {
    return administration.fail(id(a), sid(a), id, body.errorCode());
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
