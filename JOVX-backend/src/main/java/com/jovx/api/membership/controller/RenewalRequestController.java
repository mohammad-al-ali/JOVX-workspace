package com.jovx.api.membership.controller;

import static com.jovx.api.membership.controller.MembershipAdminController.id;
import static com.jovx.api.membership.controller.MembershipAdminController.sid;

import com.jovx.api.membership.dto.RenewalRequestDtos.*;
import com.jovx.api.membership.model.RenewalRequests.RenewalStatus;
import com.jovx.api.membership.service.RenewalRequestService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/** Membership renewal requests (owner decisions 2026-12-13; moved from Supabase membership-renewal). */
@RestController
@Profile("local-postgres")
public class RenewalRequestController {
  static final String STAFF = "hasRole('SUPER_ADMIN') or hasAuthority('member.manage')";
  private final RenewalRequestService service;

  public RenewalRequestController(RenewalRequestService service) {
    this.service = service;
  }

  @GetMapping("/api/v1/member/renewal")
  @PreAuthorize("hasRole('MEMBER')")
  @Operation(summary = "Renewing the card holder's own plan: price, duration and the current request",
      description = "request is the pending request, else the latest one, else null. 404 MEMBER_NOT_FOUND;"
          + " 409 PLAN_UNAVAILABLE.")
  public RenewalQuote memberRenewalQuote(JwtAuthenticationToken a) {
    return service.quote(id(a), sid(a));
  }

  @PostMapping("/api/v1/member/renewal-requests")
  @PreAuthorize("hasRole('MEMBER')")
  @Operation(summary = "Ask for a renewal of the card holder's own plan",
      description = "Records the request only: nothing is charged and the term does not change until staff approve"
          + " it. A retry with the same clientKey, or a new call while one is pending, returns that request."
          + " 409 RENEWAL_QUOTE_CHANGED when the expiry or price differ from what the member saw;"
          + " 409 PLAN_UNAVAILABLE; 404 MEMBER_NOT_FOUND.")
  public RenewalRequestView createRenewalRequest(JwtAuthenticationToken a, @Valid @RequestBody CreateRenewalRequest body) {
    return service.request(id(a), sid(a), body);
  }

  @GetMapping("/api/v1/admin/renewal-requests")
  @PreAuthorize(STAFF)
  @Operation(summary = "Renewal requests by status",
      description = "status defaults to PENDING (oldest first); the others are newest first. memberNumber matches"
          + " the whole number. limit 1..100 (default 30).")
  public AdminRenewalRequestPage adminRenewalRequests(
      JwtAuthenticationToken a,
      @RequestParam(required = false) RenewalStatus status,
      @RequestParam(required = false) String memberNumber,
      @RequestParam(required = false) Integer offset,
      @RequestParam(required = false) Integer limit) {
    return service.list(id(a), sid(a), status, memberNumber, offset, limit);
  }

  @PostMapping("/api/v1/admin/renewal-requests/{requestId}/approval")
  @PreAuthorize(STAFF)
  @Operation(summary = "Approve a paid renewal request",
      description = "Renews like a direct renewal of the requested plan at its current price and records the"
          + " payment. Repeating it returns the approved request. 404 RENEWAL_REQUEST_NOT_FOUND;"
          + " 409 RENEWAL_REQUEST_CLOSED, PLAN_INACTIVE or REQUEST_ID_REUSED (a retry with another method).")
  public AdminRenewalRequestView approveRenewalRequest(
      JwtAuthenticationToken a, @PathVariable UUID requestId, @Valid @RequestBody ApproveRenewalRequest body) {
    return service.approve(id(a), sid(a), requestId, body);
  }

  @PostMapping("/api/v1/admin/renewal-requests/{requestId}/rejection")
  @PreAuthorize(STAFF)
  @Operation(summary = "Reject a renewal request with a reason",
      description = "The member sees the reason. Repeating it returns the rejected request."
          + " 400 REASON_REQUIRED; 404 RENEWAL_REQUEST_NOT_FOUND; 409 RENEWAL_REQUEST_CLOSED.")
  public AdminRenewalRequestView rejectRenewalRequest(
      JwtAuthenticationToken a, @PathVariable UUID requestId, @Valid @RequestBody RejectRenewalRequest body) {
    return service.reject(id(a), sid(a), requestId, body);
  }
}
