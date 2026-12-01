package com.jovx.api.membership.controller;

import static com.jovx.api.membership.controller.MembershipAdminController.id;
import static com.jovx.api.membership.controller.MembershipAdminController.sid;

import com.jovx.api.membership.dto.MembershipDtos.FamilyOverview;
import com.jovx.api.membership.dto.MembershipDtos.RemoveFamilyAccountRequest;
import com.jovx.api.membership.service.FamilyAdminService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/** Administration: the family accounts of a member, seen and removed by staff. */
@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('member.manage')")
public class FamilyAdminController {
  private static final String ACCOUNTS = "/api/v1/admin/members/{memberId}/family-accounts";
  private final FamilyAdminService service;

  public FamilyAdminController(FamilyAdminService service) {
    this.service = service;
  }

  @GetMapping(ACCOUNTS)
  @Operation(summary = "List a member's family accounts",
      description = "The accounts that take a slot now, oldest first, with their name and phone; slots is the"
          + " family size of the member's current plan. Removed accounts are not listed: their name and phone"
          + " are erased. Needs SUPER_ADMIN or member.manage. 404 MEMBER_NOT_FOUND.")
  public FamilyOverview listMemberFamilyAccounts(JwtAuthenticationToken a, @PathVariable UUID memberId) {
    return service.list(id(a), sid(a), memberId);
  }

  @PostMapping(ACCOUNTS + "/{accountId}/removal")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Remove a member's family account for good",
      description = "The same removal the card holder can do: signs the account out, erases its name, phone and"
          + " PIN and frees its slot, so the phone can be registered again. The body is optional; reason (at most"
          + " 300 characters) is kept in the audit trail with the staff account and is not shown to the member."
          + " The card holder receives a FAMILY_ACCOUNT_REMOVED notification. Removing it again succeeds and"
          + " records nothing. Needs SUPER_ADMIN or member.manage. 400 INVALID_REQUEST; 404 MEMBER_NOT_FOUND, or"
          + " FAMILY_ACCOUNT_NOT_FOUND also for another member's account.")
  public void removeMemberFamilyAccount(
      JwtAuthenticationToken a, @PathVariable UUID memberId, @PathVariable UUID accountId,
      @Valid @RequestBody(required = false) RemoveFamilyAccountRequest body) {
    service.remove(id(a), sid(a), memberId, accountId, body == null ? null : body.reason());
  }
}
