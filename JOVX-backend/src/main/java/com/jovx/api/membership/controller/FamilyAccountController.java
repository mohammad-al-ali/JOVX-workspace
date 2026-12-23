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

/**
 * The card holder's family accounts, which a family account itself cannot manage, and the family account's
 * own page.
 */
@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('MEMBER')")
public class FamilyAccountController {
  private static final String ACCOUNTS = "/api/v1/member/family-accounts";
  private final FamilyAccountService service;

  public FamilyAccountController(FamilyAccountService service) {
    this.service = service;
  }

  @GetMapping("/api/v1/member/family-profile")
  @PreAuthorize("hasRole('FAMILY_MEMBER')")
  @Operation(summary = "The signed-in family account and the membership it uses",
      description = "The card holder is shown by name and member number, without phone or card code. state, expiresAt and daysRemaining are the"
          + " holder's term; canShowQr tells whether POST /member/scan-token would answer now."
          + " pointsEarned is the points this account's own purchases credited to the holder (cancelled sales excluded;"
          + " 0 without purchases): the only points the account sees. 404 FAMILY_ACCOUNT_NOT_FOUND or MEMBER_NOT_FOUND.")
  public FamilyProfile familyProfile(JwtAuthenticationToken a) {
    return service.profile(id(a), sid(a));
  }

  @GetMapping(ACCOUNTS)
  @Operation(summary = "List the card holder's family accounts",
      description = "slots is the family size of the holder's current plan and used the accounts that take one,"
          + " oldest first. pointsEarned is, per account, the points its own purchases credited to the holder's"
          + " balance (cancelled sales excluded; 0 without purchases). 404 MEMBER_NOT_FOUND.")
  public FamilyOverview listFamilyAccounts(JwtAuthenticationToken a) {
    return service.list(id(a), sid(a));
  }

  @PostMapping(ACCOUNTS)
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(summary = "Create a sign-in account for a family member",
      description = "The holder chooses the name, the phone and a six-digit PIN and hands them over; the account"
          + " signs in with that phone and uses the holder's card. requestId makes retries safe: the same request"
          + " returns the same account. 400 INVALID_REQUEST, PIN_TOO_WEAK (the chosen PIN is too easy to guess) or"
          + " INVALID_PHONE_NUMBER; 404 MEMBER_NOT_FOUND;"
          + " 409 MEMBERSHIP_EXPIRED, FAMILY_SLOTS_FULL, PHONE_ALREADY_REGISTERED or REQUEST_ID_REUSED (the request"
          + " id of an account that was removed since, or sent again with another phone: use a new id whenever"
          + " the form changes); 429 RATE_LIMITED after 10 calls in 24 hours.")
  public FamilyAccountView createFamilyAccount(
      JwtAuthenticationToken a, @Valid @RequestBody CreateFamilyAccountRequest body) {
    return service.create(id(a), sid(a), body);
  }

  @PutMapping(ACCOUNTS + "/{accountId}/pin")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Give a family account a new PIN",
      description = "For a forgotten PIN: the holder chooses six digits and hands them over. The account is signed"
          + " out everywhere and its lockout ends. A family account that knows its PIN changes it itself with"
          + " PUT /account/pin. 400 INVALID_REQUEST or PIN_TOO_WEAK (the chosen PIN is too easy to guess);"
          + " 404 FAMILY_ACCOUNT_NOT_FOUND, also for a removed account and"
          + " for another holder's.")
  public void resetFamilyAccountPin(
      JwtAuthenticationToken a, @PathVariable UUID accountId, @Valid @RequestBody FamilyPinRequest body) {
    service.resetPin(id(a), sid(a), accountId, body);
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
