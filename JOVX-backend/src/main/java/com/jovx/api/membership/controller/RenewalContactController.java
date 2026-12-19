package com.jovx.api.membership.controller;

import static com.jovx.api.membership.controller.MembershipAdminController.id;
import static com.jovx.api.membership.controller.MembershipAdminController.sid;

import com.jovx.api.membership.dto.RenewalContactDtos.*;
import com.jovx.api.membership.service.RenewalContactService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import org.springframework.context.annotation.Profile;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/** The staff WhatsApp number members contact to renew (owner decision 2026-12-13). */
@RestController
@Profile("local-postgres")
public class RenewalContactController {
  static final String PATH = "/api/v1/admin/settings/renewal-contact";
  private final RenewalContactService service;

  public RenewalContactController(RenewalContactService service) {
    this.service = service;
  }

  @GetMapping(PATH)
  @PreAuthorize("hasRole('SUPER_ADMIN')")
  @Operation(summary = "The staff WhatsApp number for membership renewal",
      description = "SUPER_ADMIN only. whatsappPhone is E.164, or null while none is set.")
  public RenewalContactView adminRenewalContact(JwtAuthenticationToken a) {
    return service.forAdmin(id(a), sid(a));
  }

  @PutMapping(PATH)
  @PreAuthorize("hasRole('SUPER_ADMIN')")
  @Operation(summary = "Set or clear the staff WhatsApp number for membership renewal",
      description = "SUPER_ADMIN only. Null or blank clears it, and the member app then hides the renewal button."
          + " The number is typed with a country code (+ or 00), or as a Syrian number without one."
          + " The answer carries the stored E.164 form. 400 INVALID_PHONE_NUMBER or INVALID_REQUEST.")
  public RenewalContactView updateRenewalContact(JwtAuthenticationToken a, @Valid @RequestBody RenewalContactRequest body) {
    return service.update(id(a), sid(a), body);
  }

  @GetMapping("/api/v1/member/renewal-contact")
  @PreAuthorize("hasRole('MEMBER')")
  @Operation(summary = "Where the card holder sends a renewal on WhatsApp",
      description = "whatsappPhone is E.164, or null: then the app hides the renewal button.")
  public RenewalContactView memberRenewalContact(JwtAuthenticationToken a) {
    return service.forMember(id(a), sid(a));
  }

  /** Public: a visitor or a family member asks the staff how to get a card (owner decision 2026-12-19). */
  @GetMapping("/api/v1/public/card-contact")
  @Operation(summary = "Where anyone asks the staff on WhatsApp how to get a card",
      description = "Public, no session. The same number as the renewal contact. whatsappPhone is E.164, or null:"
          + " then the app hides the button.")
  public RenewalContactView publicCardContact() {
    return service.forPublic();
  }
}
