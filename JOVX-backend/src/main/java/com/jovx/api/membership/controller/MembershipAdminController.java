package com.jovx.api.membership.controller;

import com.jovx.api.membership.dto.MembershipDtos.*;
import com.jovx.api.membership.model.MembershipModels.CardStatus;
import com.jovx.api.membership.model.MembershipModels.MemberFilter;
import com.jovx.api.membership.service.MembershipAdminService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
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
  @Operation(summary = "List or search members",
      description = "q matches a name, phone or member number; without it the newest members are listed."
          + " filter looks at every member, not only the newest, and returns the newest matches.")
  public List<MemberSummary> members(JwtAuthenticationToken a, @RequestParam(required = false) String q,
      @RequestParam(required = false) MemberFilter filter) {
    return service.search(id(a), sid(a), q, filter);
  }

  @PostMapping("/api/v1/admin/members")
  @Operation(summary = "Sell a membership with a printed card",
      description = "The seller may type the recovery code printed with the card; the member later resets a"
          + " forgotten PIN with it. Only a hash is stored, so it cannot be read back. Without it the member is"
          + " given a code at activation. Without payment the sale is recorded as cash. A retry with the same"
          + " requestId returns the first sale. 400 INVALID_CARD_CODE, INVALID_RECOVERY_CODE or INVALID_REQUEST;"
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

  @PostMapping("/api/v1/admin/members/{memberId}/card/reactivation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Bring a member's suspended card back into use",
      description = "404 MEMBER_NOT_FOUND; 409 CARD_NOT_SUSPENDED.")
  public void reactivateCard(JwtAuthenticationToken a, @PathVariable UUID memberId) {
    service.reactivateCard(id(a), sid(a), memberId);
  }

  @PutMapping("/api/v1/admin/members/{memberId}/card")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Give a member another printed card",
      description = "The earlier card stops for good; the membership, points and PIN stay. 400 INVALID_CARD_CODE,"
          + " INVALID_RECOVERY_CODE or INVALID_REQUEST; 404 MEMBER_NOT_FOUND; 409 CARD_NOT_AVAILABLE when the card"
          + " is or was already someone's.")
  public void replaceCard(
      JwtAuthenticationToken a, @PathVariable UUID memberId, @Valid @RequestBody ReplaceCardRequest body) {
    service.replaceCard(id(a), sid(a), memberId, body);
  }

  @PutMapping("/api/v1/admin/members/{memberId}/identity")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Correct a member's name and phone",
      description = "The member signs in with the new phone from now on; PIN, sessions and card stay."
          + " 400 INVALID_REQUEST; 404 MEMBER_NOT_FOUND; 409 PHONE_ALREADY_REGISTERED.")
  public void updateMemberIdentity(
      JwtAuthenticationToken a, @PathVariable UUID memberId, @Valid @RequestBody MemberIdentityRequest body) {
    service.updateIdentity(id(a), sid(a), memberId, body);
  }

  @PutMapping("/api/v1/admin/members/{memberId}/pin")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Reset a member's PIN",
      description = "Replaces the PIN, clears the lockout, ends every session and retires the recovery code."
          + " 400 INVALID_REQUEST or PIN_TOO_WEAK (the chosen PIN is too easy to guess); 404 MEMBER_NOT_FOUND;"
          + " 409 MEMBER_NOT_CLAIMED or TARGET_MUST_BE_MEMBER.")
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
