package com.jovx.api.partners.controller;

import com.jovx.api.partners.dto.PartnerDtos.LogoApprovalRequest;
import com.jovx.api.partners.dto.PartnerDtos.LogoRejectionRequest;
import com.jovx.api.partners.dto.PartnerDtos.StoreLogoView;
import com.jovx.api.partners.service.StoreLogoService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import jakarta.validation.Valid;
import java.io.IOException;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

/**
 * The logo of a store (owner decision 2026-12-23): the partner owner submits and removes it, administration approves or
 * refuses a new one. Members see a logo only after it is approved.
 */
@RestController
@Profile("local-postgres")
public class StoreLogoController {
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private static final String OWNER = "hasRole('PARTNER')";
  private static final String ADMIN_STORES = "hasRole('SUPER_ADMIN') or hasAuthority('partner.store.manage')";
  private final StoreLogoService logos;

  public StoreLogoController(StoreLogoService logos) {
    this.logos = logos;
  }

  @PutMapping(path = "/api/v1/partner/stores/{storeId}/logo", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @PreAuthorize(OWNER)
  @Operation(operationId = "uploadStoreLogo", summary = "Submit a new logo for a store",
      description = "Partner owner only, for its own store. Multipart part 'file': JPEG or PNG up to 2 MB; stored"
          + " re-encoded as JPEG (at most 1200 px on the long side) without metadata. The logo is NOT public yet: it"
          + " waits for administration (logoReviewStatus PENDING, pendingLogoUrl) and replaces a submission that was"
          + " still waiting; the approved logo, if any, stays public until the new one is approved. Errors: 400"
          + " IMAGE_TOO_LARGE, IMAGE_TYPE_NOT_ALLOWED or IMAGE_UNREADABLE; 403; 404 STORE_NOT_FOUND; 409"
          + " IMAGE_UPLOAD_IN_PROGRESS; 413 IMAGE_TOO_LARGE above the request limit; 502 IMAGE_STORAGE_FAILED; 503"
          + " IMAGE_STORAGE_NOT_CONFIGURED or IMAGE_PROCESSING_BUSY. A refused call changes nothing.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "413", description = "IMAGE_TOO_LARGE: over the request limit",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "502", description = "IMAGE_STORAGE_FAILED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "503", description = "IMAGE_STORAGE_NOT_CONFIGURED or IMAGE_PROCESSING_BUSY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public StoreLogoView upload(
      JwtAuthenticationToken actor, @PathVariable UUID storeId, @RequestPart("file") MultipartFile file) {
    byte[] bytes;
    try {
      bytes = file.getBytes();
    } catch (IOException e) {
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "IMAGE_UNREADABLE");
    }
    return logos.submit(id(actor), sid(actor), storeId, bytes);
  }

  @DeleteMapping("/api/v1/partner/stores/{storeId}/logo")
  @PreAuthorize(OWNER)
  @Operation(operationId = "removeStoreLogo", summary = "Remove the newest logo state of a store",
      description = "Partner owner only, for its own store. Removes one thing per call, the newest first: a submission"
          + " that waits for administration (the approved logo stays public); otherwise a refusal note (the approved"
          + " logo stays); otherwise the approved logo, after which members see none. Removed images are deleted from"
          + " storage. Nothing to remove answers the unchanged state, so do not repeat a DELETE blindly after a"
          + " timeout: read the store first. Errors: 403; 404 STORE_NOT_FOUND.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  public StoreLogoView remove(JwtAuthenticationToken actor, @PathVariable UUID storeId) {
    return logos.remove(id(actor), sid(actor), storeId);
  }

  @PostMapping("/api/v1/admin/partners/{partnerId}/stores/{storeId}/logo/approval")
  @PreAuthorize(ADMIN_STORES)
  @Operation(operationId = "approveStoreLogo", summary = "Approve a store's waiting logo",
      description = "SUPER_ADMIN or partner.store.manage. The waiting logo becomes the public one (logoUrl) and the"
          + " one it replaces is deleted; the partner owner is notified (STORE_LOGO_REVIEWED, by an event handled in the notifications module)."
          + " pendingLogoUrl names the logo the reviewer saw: if the partner sent another since, nothing is approved."
          + " Approving again after it was approved answers the same state. Errors: 400 INVALID_REQUEST; 403; 404"
          + " PARTNER_NOT_FOUND or STORE_NOT_FOUND; 409 LOGO_NOT_PENDING or LOGO_CHANGED_RELOAD.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  public StoreLogoView approve(JwtAuthenticationToken actor, @PathVariable UUID partnerId, @PathVariable UUID storeId,
      @Valid @RequestBody LogoApprovalRequest body) {
    return logos.approve(id(actor), sid(actor), partnerId, storeId, body.pendingLogoUrl());
  }

  @PostMapping("/api/v1/admin/partners/{partnerId}/stores/{storeId}/logo/rejection")
  @PreAuthorize(ADMIN_STORES)
  @Operation(operationId = "rejectStoreLogo", summary = "Refuse a store's waiting logo",
      description = "SUPER_ADMIN or partner.store.manage. The reason (required, up to 300 characters) is shown to the"
          + " partner and the owner is notified (STORE_LOGO_REVIEWED). The refused image is deleted; the approved logo"
          + " stays public. Refusing again with the same reason answers the same state. Errors: 400 INVALID_REQUEST or"
          + " REASON_REQUIRED; 403; 404 PARTNER_NOT_FOUND or STORE_NOT_FOUND; 409 LOGO_NOT_PENDING or"
          + " LOGO_CHANGED_RELOAD (the partner sent another logo than pendingLogoUrl).")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  public StoreLogoView reject(
      JwtAuthenticationToken actor, @PathVariable UUID partnerId, @PathVariable UUID storeId,
      @Valid @RequestBody LogoRejectionRequest body) {
    return logos.reject(id(actor), sid(actor), partnerId, storeId, body.reason(), body.pendingLogoUrl());
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
