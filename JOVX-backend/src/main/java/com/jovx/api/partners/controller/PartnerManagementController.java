package com.jovx.api.partners.controller;

import com.jovx.api.partners.dto.PartnerDtos.*;
import com.jovx.api.partners.service.PartnerLifecycleService;
import com.jovx.api.partners.service.PartnerManagementService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.*;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/** Post-registration management of a partner's stores: administration paths and the owner's own. */
@RestController
@Profile("local-postgres")
public class PartnerManagementController {
  private static final String ADMIN_READ =
      "hasRole('SUPER_ADMIN') or hasAnyAuthority('partner.create','partner.store.manage','partner.suspend',"
          + "'partner.tier.manage')";
  private static final String ADMIN_SUSPEND = "hasRole('SUPER_ADMIN') or hasAuthority('partner.suspend')";
  private static final String ADMIN_CREATE = "hasRole('SUPER_ADMIN') or hasAuthority('partner.create')";
  private static final String ADMIN_STORES =
      "hasRole('SUPER_ADMIN') or hasAuthority('partner.store.manage')";
  private static final String ADMIN_TIER = "hasRole('SUPER_ADMIN') or hasAuthority('partner.tier.manage')";
  private static final String ADMIN_PIN = "hasRole('SUPER_ADMIN') or hasAuthority('partner.pin.reset')";
  private static final String OWNER = "hasRole('PARTNER')";
  private final PartnerManagementService partners;
  private final PartnerLifecycleService lifecycle;

  public PartnerManagementController(PartnerManagementService partners, PartnerLifecycleService lifecycle) {
    this.partners = partners;
    this.lifecycle = lifecycle;
  }

  @PutMapping("/api/v1/admin/partners/{partnerId}/status")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(ADMIN_SUSPEND)
  public void partnerStatus(
      JwtAuthenticationToken actor, @PathVariable UUID partnerId, @Valid @RequestBody PartnerStatusRequest body) {
    lifecycle.setStatus(id(actor), sid(actor), partnerId, body);
  }

  @PostMapping("/api/v1/admin/partners/{partnerId}/termination")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize("hasRole('SUPER_ADMIN')")
  public void terminate(
      JwtAuthenticationToken actor, @PathVariable UUID partnerId, @Valid @RequestBody TerminationRequest body) {
    lifecycle.terminate(id(actor), sid(actor), partnerId, body);
  }

  @GetMapping("/api/v1/admin/partners/{partnerId}/employees")
  @PreAuthorize(ADMIN_READ)
  public List<EmployeeView> partnerEmployees(JwtAuthenticationToken actor, @PathVariable UUID partnerId) {
    return lifecycle.employees(id(actor), sid(actor), partnerId);
  }

  @PutMapping("/api/v1/admin/partners/{partnerId}/employees/{userId}/status")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(ADMIN_SUSPEND)
  public void employeeStatus(
      JwtAuthenticationToken actor,
      @PathVariable UUID partnerId,
      @PathVariable UUID userId,
      @Valid @RequestBody EmployeeAdminStatusRequest body) {
    lifecycle.employeeStatus(id(actor), sid(actor), partnerId, userId, body);
  }

  // ---- administration ----

  @GetMapping("/api/v1/admin/partners")
  @PreAuthorize(ADMIN_READ)
  public List<PartnerSummary> list(
      JwtAuthenticationToken actor,
      @RequestParam(required = false) @Size(max = 100) String q,
      @RequestParam(required = false) @Pattern(regexp = "PENDING|ACTIVE|SUSPENDED|TERMINATED")
          String status,
      @RequestParam(defaultValue = "0") @Min(0) int offset,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int limit) {
    return partners.list(id(actor), sid(actor), q, status, offset, limit);
  }

  @GetMapping("/api/v1/admin/partners/{partnerId}")
  @PreAuthorize(ADMIN_READ)
  public PartnerDetail detail(JwtAuthenticationToken actor, @PathVariable UUID partnerId) {
    return partners.detail(id(actor), sid(actor), partnerId);
  }

  @PutMapping("/api/v1/admin/partners/{partnerId}/discount")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(ADMIN_CREATE)
  public void discount(
      JwtAuthenticationToken actor,
      @PathVariable UUID partnerId,
      @Valid @RequestBody DiscountRequest body) {
    partners.discount(id(actor), sid(actor), partnerId, body.discountPercent());
  }

  @PutMapping("/api/v1/admin/partners/{partnerId}/contact-phone")
  @PreAuthorize(ADMIN_CREATE)
  @io.swagger.v3.oas.annotations.Operation(
      operationId = "setPartnerContactPhone", summary = "Set, change or clear a partner's own contact phone",
      description = "The partner's own WhatsApp number, not its login phone and not a store's contactPhone."
          + " partnerContactPhone is typed as a Syrian number or with a country code and stored as E.164; null or"
          + " blank clears it, and then the member app shows no WhatsApp button. The answer carries the stored form."
          + " Errors: 400 INVALID_PHONE_NUMBER or INVALID_REQUEST, 403, 404 PARTNER_NOT_FOUND.")
  public PartnerContactPhoneView contactPhone(
      JwtAuthenticationToken actor,
      @PathVariable UUID partnerId,
      @Valid @RequestBody PartnerContactPhoneRequest body) {
    return partners.adminContactPhone(id(actor), sid(actor), partnerId, body);
  }

  @PutMapping("/api/v1/admin/partners/{partnerId}/tier")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(ADMIN_TIER)
  @io.swagger.v3.oas.annotations.Operation(
      operationId = "setPartnerTier", summary = "Give a partner a tier until a date, or make it regular",
      description = "GOLD, SILVER or BRONZE needs expiresOn (YYYY-MM-DD, the last day in Asia/Damascus time); at the end"
          + " of that day the partner is regular again with no further call. REGULAR takes effect at once and refuses"
          + " expiresOn. Errors: 400 INVALID_TIER or INVALID_TIER_EXPIRY, 404 PARTNER_NOT_FOUND, 409 PARTNER_TERMINATED.")
  public void tier(
      JwtAuthenticationToken actor, @PathVariable UUID partnerId, @Valid @RequestBody TierRequest body) {
    partners.tier(id(actor), sid(actor), partnerId, body.tier(), body.expiresOn());
  }

  @PutMapping("/api/v1/admin/partners/{partnerId}/pin")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(ADMIN_PIN)
  @io.swagger.v3.oas.annotations.Operation(
      summary = "Reset a partner's PIN",
      description = "Replaces the PIN, clears the lockout and ends every session of the partner."
          + " Errors: 400 INVALID_REQUEST or PIN_TOO_WEAK (the chosen PIN is too easy to guess), 404 PARTNER_NOT_FOUND,"
          + " 409 TARGET_MUST_BE_PARTNER.")
  public void resetPin(
      JwtAuthenticationToken actor,
      @PathVariable UUID partnerId,
      @Valid @RequestBody EmployeePinRequest body) {
    partners.resetPin(id(actor), sid(actor), partnerId, body.pin());
  }

  @PostMapping("/api/v1/admin/partners/{partnerId}/stores")
  @ResponseStatus(HttpStatus.CREATED)
  @PreAuthorize(ADMIN_STORES)
  @io.swagger.v3.oas.annotations.Operation(
      summary = "Add the store of a partner that has none",
      description = "A partner has exactly one store (owner decision 2026-12-16); it is created with the partner."
          + " Errors: 400 validation codes, 404 PARTNER_NOT_FOUND, 409 PARTNER_STORE_EXISTS (the partner already has"
          + " its store: edit it instead).")
  public StoreCreatedResponse addStore(
      JwtAuthenticationToken actor,
      @PathVariable UUID partnerId,
      @Valid @RequestBody StoreRequest body) {
    return partners.adminAddStore(id(actor), sid(actor), partnerId, body);
  }

  @PutMapping("/api/v1/admin/partners/{partnerId}/stores/{storeId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(ADMIN_STORES)
  public void editStore(
      JwtAuthenticationToken actor,
      @PathVariable UUID partnerId,
      @PathVariable UUID storeId,
      @Valid @RequestBody StoreRequest body) {
    partners.adminEditStore(id(actor), sid(actor), partnerId, storeId, body);
  }

  @PutMapping("/api/v1/admin/partners/{partnerId}/stores/{storeId}/status")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(ADMIN_STORES)
  public void storeStatus(
      JwtAuthenticationToken actor,
      @PathVariable UUID partnerId,
      @PathVariable UUID storeId,
      @Valid @RequestBody StatusRequest body) {
    partners.adminStoreStatus(id(actor), sid(actor), partnerId, storeId, body.status());
  }

  @PutMapping("/api/v1/admin/partners/{partnerId}/stores/{storeId}/hours")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(ADMIN_STORES)
  public void storeHours(
      JwtAuthenticationToken actor,
      @PathVariable UUID partnerId,
      @PathVariable UUID storeId,
      @Valid @RequestBody StoreHoursRequest body) {
    partners.adminStoreHours(id(actor), sid(actor), partnerId, storeId, body);
  }

  // ---- owning partner ----

  @GetMapping("/api/v1/partner/profile")
  @PreAuthorize(OWNER)
  public PartnerDetail profile(JwtAuthenticationToken actor) {
    return partners.profile(id(actor), sid(actor));
  }

  @GetMapping("/api/v1/partner/contact-phone")
  @PreAuthorize(OWNER)
  @io.swagger.v3.oas.annotations.Operation(
      operationId = "ownPartnerContactPhone", summary = "The partner's own contact phone",
      description = "Partner owner only. partnerContactPhone is E.164, or null while none is set.")
  public PartnerContactPhoneView ownContactPhone(JwtAuthenticationToken actor) {
    return partners.ownContactPhone(id(actor), sid(actor));
  }

  @PutMapping("/api/v1/partner/contact-phone")
  @PreAuthorize(OWNER)
  @io.swagger.v3.oas.annotations.Operation(
      operationId = "setOwnPartnerContactPhone", summary = "Set, change or clear the partner's own contact phone",
      description = "Partner owner only, for its own partner. The number members open on WhatsApp: typed as a Syrian"
          + " number or with a country code, stored as E.164; null or blank clears it. The answer carries the stored"
          + " form. Errors: 400 INVALID_PHONE_NUMBER or INVALID_REQUEST, 403.")
  public PartnerContactPhoneView setOwnContactPhone(
      JwtAuthenticationToken actor, @Valid @RequestBody PartnerContactPhoneRequest body) {
    return partners.ownSetContactPhone(id(actor), sid(actor), body);
  }

  @PostMapping("/api/v1/partner/stores")
  @ResponseStatus(HttpStatus.CREATED)
  @PreAuthorize(OWNER)
  @io.swagger.v3.oas.annotations.Operation(
      summary = "Add the store of the signed-in partner when it has none",
      description = "A partner has exactly one store (owner decision 2026-12-16); it is created with the partner."
          + " Errors: 400 validation codes, 409 PARTNER_STORE_EXISTS (the partner already has its store: edit it instead).")
  public StoreCreatedResponse ownAddStore(
      JwtAuthenticationToken actor, @Valid @RequestBody StoreRequest body) {
    return partners.ownAddStore(id(actor), sid(actor), body);
  }

  @PutMapping("/api/v1/partner/stores/{storeId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(OWNER)
  public void ownEditStore(
      JwtAuthenticationToken actor,
      @PathVariable UUID storeId,
      @Valid @RequestBody StoreRequest body) {
    partners.ownEditStore(id(actor), sid(actor), storeId, body);
  }

  @PutMapping("/api/v1/partner/stores/{storeId}/status")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(OWNER)
  public void ownStoreStatus(
      JwtAuthenticationToken actor,
      @PathVariable UUID storeId,
      @Valid @RequestBody StatusRequest body) {
    partners.ownStoreStatus(id(actor), sid(actor), storeId, body.status());
  }

  @PutMapping("/api/v1/partner/stores/{storeId}/hours")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(OWNER)
  public void ownStoreHours(
      JwtAuthenticationToken actor,
      @PathVariable UUID storeId,
      @Valid @RequestBody StoreHoursRequest body) {
    partners.ownStoreHours(id(actor), sid(actor), storeId, body);
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
