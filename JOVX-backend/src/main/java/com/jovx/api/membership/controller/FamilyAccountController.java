package com.jovx.api.membership.controller;

import static com.jovx.api.membership.controller.MembershipAdminController.id;
import static com.jovx.api.membership.controller.MembershipAdminController.sid;

import com.jovx.api.membership.dto.MembershipDtos.*;
import com.jovx.api.membership.service.FamilyAccountService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/** The card holder's family accounts. A family account itself cannot use these routes. */
@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('MEMBER')")
public class FamilyAccountController {
  private static final String ACCOUNTS = "/api/v1/member/family-accounts";
  private final FamilyAccountService service;

  public FamilyAccountController(FamilyAccountService service) {
    this.service = service;
  }

  @GetMapping(ACCOUNTS)
  @Operation(summary = "List the card holder's family accounts",
      description = "slots is the family size of the holder's current plan and used the accounts that take one,"
          + " oldest first. 404 MEMBER_NOT_FOUND.")
  public FamilyOverview listFamilyAccounts(JwtAuthenticationToken a) {
    return service.list(id(a), sid(a));
  }

  @PostMapping(ACCOUNTS)
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(summary = "Create a sign-in account for a family member",
      description = "The holder chooses the name, the phone and a six-digit PIN and hands them over; the account"
          + " signs in with that phone and uses the holder's card. requestId makes retries safe: the same request"
          + " returns the same account. 400 INVALID_REQUEST or INVALID_PHONE_NUMBER; 404 MEMBER_NOT_FOUND;"
          + " 409 MEMBERSHIP_EXPIRED, FAMILY_SLOTS_FULL, PHONE_ALREADY_REGISTERED or REQUEST_ID_REUSED (the request"
          + " id of an account that was removed since, or sent again with another phone: use a new id whenever"
          + " the form changes); 429 RATE_LIMITED after 10 calls in 24 hours.")
  public FamilyAccountView createFamilyAccount(
      JwtAuthenticationToken a, @Valid @RequestBody CreateFamilyAccountRequest body) {
    return service.create(id(a), sid(a), body);
  }

  @DeleteMapping(ACCOUNTS + "/{accountId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Remove a family account for good",
      description = "Signs the account out, erases its name, phone and PIN and frees its slot; the phone can be used"
          + " again. Removing it again succeeds. 404 FAMILY_ACCOUNT_NOT_FOUND, also for another holder's account.")
  public void removeFamilyAccount(JwtAuthenticationToken a, @PathVariable UUID accountId) {
    service.remove(id(a), sid(a), accountId);
  }
}
