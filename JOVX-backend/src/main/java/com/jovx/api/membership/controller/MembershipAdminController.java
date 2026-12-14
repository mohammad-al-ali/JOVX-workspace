package com.jovx.api.membership.controller;

import com.jovx.api.membership.dto.MembershipDtos.*;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.service.MembershipAdminService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.*;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/** Administration: plans, printed-card stock, membership sale and renewal, card suspension, PIN reset. */
@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('member.manage')")
public class MembershipAdminController {
  private final MembershipAdminService service;

  public MembershipAdminController(MembershipAdminService service) {
    this.service = service;
  }

  @GetMapping("/api/v1/admin/membership-plans")
  public List<PlanView> plans(JwtAuthenticationToken a) {
    return service.plans(id(a), sid(a));
  }

  @PostMapping("/api/v1/admin/membership-plans")
  @ResponseStatus(HttpStatus.CREATED)
  public PlanView createPlan(JwtAuthenticationToken a, @Valid @RequestBody PlanRequest body) {
    return service.createPlan(id(a), sid(a), body);
  }

  @PutMapping("/api/v1/admin/membership-plans/{planId}")
  public PlanView updatePlan(JwtAuthenticationToken a, @PathVariable UUID planId, @Valid @RequestBody PlanRequest body) {
    return service.updatePlan(id(a), sid(a), planId, body);
  }

  @GetMapping("/api/v1/admin/member-cards")
  public CardStock cards(
      JwtAuthenticationToken a,
      @RequestParam(required = false) CardStatus status,
      @RequestParam(required = false) String q) {
    return service.cards(id(a), sid(a), status, q);
  }

  @PostMapping("/api/v1/admin/member-cards/batches")
  public CardBatchResult registerCards(JwtAuthenticationToken a, @Valid @RequestBody CardBatchRequest body) {
    return service.registerCards(id(a), sid(a), body);
  }

  @GetMapping("/api/v1/admin/members")
  @Operation(summary = "List members, newest first, one page at a time",
      description = "Filters are optional and combine with AND: q (name, phone or member number), state"
          + " (ACTIVE while the expiry is in the future, EXPIRED from the expiry instant on), activated (true once"
          + " the member has set a first PIN with the card), cardStatus (ASSIGNED or SUSPENDED) and planId."
          + " Order is newest member first, then by id, so pages never repeat or skip a row. The page is"
          + " offset/limit (default 0/50, limit 1..100); ask for limit+1 rows to know whether a next page exists."
          + " Without parameters the answer is the 50 newest members. 400 for an invalid value.")
  public List<MemberSummary> members(
      JwtAuthenticationToken a,
      @RequestParam(required = false) @Size(max = 100) String q,
      @RequestParam(required = false) @Pattern(regexp = "ACTIVE|EXPIRED") String state,
      @RequestParam(required = false) Boolean activated,
      @RequestParam(required = false) @Pattern(regexp = "ASSIGNED|SUSPENDED") String cardStatus,
      @RequestParam(required = false) UUID planId,
      @RequestParam(defaultValue = "0") @Min(0) int offset,
      @RequestParam(defaultValue = "50") @Min(1) @Max(100) int limit) {
    var filter = new MemberListFilter(q, state == null ? null : MembershipState.valueOf(state), activated,
        cardStatus == null ? null : CardStatus.valueOf(cardStatus), planId);
    return service.search(id(a), sid(a), filter, offset, limit);
  }

  @PostMapping("/api/v1/admin/members")
  @Operation(summary = "Sell a membership with a printed card",
      description = "The seller types the recovery code printed with the card; the member later resets a forgotten"
          + " PIN with it. Only a hash is stored, so it cannot be read back. A retry with the same requestId"
          + " returns the first sale. 400 INVALID_CARD_CODE, INVALID_RECOVERY_CODE or INVALID_REQUEST;"
          + " 404 PLAN_NOT_FOUND; 409 CARD_NOT_AVAILABLE, PHONE_ALREADY_REGISTERED, PLAN_INACTIVE or"
          + " REQUEST_ID_REUSED (the same requestId with other details, the recovery code included).")
  public MembershipTermResult sell(JwtAuthenticationToken a, @Valid @RequestBody SellMembershipRequest body) {
    return service.sell(id(a), sid(a), body);
  }

  @GetMapping("/api/v1/admin/members/{memberId}")
  public MemberDetail member(JwtAuthenticationToken a, @PathVariable UUID memberId) {
    return service.detail(id(a), sid(a), memberId);
  }

  @PostMapping("/api/v1/admin/members/{memberId}/renewals")
  public MembershipTermResult renew(
      JwtAuthenticationToken a, @PathVariable UUID memberId, @Valid @RequestBody RenewMembershipRequest body) {
    return service.renew(id(a), sid(a), memberId, body);
  }

  @PostMapping("/api/v1/admin/members/{memberId}/card/suspension")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void suspendCard(JwtAuthenticationToken a, @PathVariable UUID memberId) {
    service.suspendCard(id(a), sid(a), memberId);
  }

  @PutMapping("/api/v1/admin/members/{memberId}/pin")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void resetPin(JwtAuthenticationToken a, @PathVariable UUID memberId, @Valid @RequestBody ResetPinRequest body) {
    service.resetPin(id(a), sid(a), memberId, body.pin());
  }

  static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
