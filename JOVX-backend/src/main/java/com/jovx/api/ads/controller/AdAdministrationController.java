package com.jovx.api.ads.controller;

import com.jovx.api.ads.dto.AdDtos.*;
import com.jovx.api.ads.service.AdAdministrationService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import jakarta.validation.Valid;
import java.io.IOException;
import java.util.List;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

/** Administration of ad places and campaigns: SUPER_ADMIN, or ADMIN with ads.manage. */
@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('ads.manage')")
public class AdAdministrationController {
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private static final String CAMPAIGN_RULES = " title: 1-80 characters once trimmed, one line (400 INVALID_AD_TITLE);"
      + " subtitle: optional, up to 160 (400 INVALID_AD_SUBTITLE); destinationType PARTNER or PRODUCT with"
      + " destinationId, NONE without (400 INVALID_AD_DESTINATION); the partner or store product must exist (400"
      + " AD_DESTINATION_NOT_FOUND) and the partner not be terminated (409 AD_PARTNER_TERMINATED); placements: one"
      + " or more of HOME_TOP, PARTNERS_LIST, STORE_TOP, POINTS_TOP (400 INVALID_PLACEMENT); startsAt and endsAt are instants"
      + " (UTC), endsAt after startsAt and after now, startsAt at most 366 days ahead (400 INVALID_AD_WINDOW,"
      + " AD_WINDOW_ENDED), at most 366 days long (400 AD_WINDOW_TOO_LONG); priority 1-100, higher shown first.";
  private final AdAdministrationService ads;

  public AdAdministrationController(AdAdministrationService ads) {
    this.ads = ads;
  }

  @GetMapping("/api/v1/admin/ads/placements")
  @Operation(operationId = "adminAdPlacements", summary = "List the ad places with their switch",
      description = "campaignsInForce counts the campaigns that would show if the place is on.")
  public List<AdPlacementView> adminAdPlacements(JwtAuthenticationToken actor) {
    return ads.placements(id(actor), sid(actor));
  }

  @PutMapping("/api/v1/admin/ads/placements/{code}")
  @Operation(operationId = "setAdPlacement", summary = "Switch an ad place on or off, and choose who sees the points place",
      description = "Off: the place answers no ads whatever its campaigns. Asking for the current state changes"
          + " nothing. audience is ALL (card holders and family members), HOLDER or FAMILY and only POINTS_TOP may"
          + " be narrowed; left out, it stays as it is. 400 INVALID_PLACEMENT or INVALID_AD_AUDIENCE.")
  public AdPlacementView setAdPlacement(
      JwtAuthenticationToken actor, @PathVariable String code, @Valid @RequestBody AdPlacementRequest body) {
    return ads.setPlacement(id(actor), sid(actor), code, body.enabled(), body.audience());
  }

  @GetMapping("/api/v1/admin/ads/campaigns")
  @Operation(operationId = "adminAdCampaigns", summary = "List ad campaigns",
      description = "Newest first. 400 INVALID_AD_STATUS, INVALID_PLACEMENT, or INVALID_QUERY for offset outside"
          + " 0-10000 or limit outside 1-100.")
  public AdCampaignPage adminAdCampaigns(
      JwtAuthenticationToken actor,
      @Parameter(schema = @Schema(allowableValues = {"ACTIVE", "PAUSED", "ARCHIVED"}))
      @RequestParam(required = false) String status,
      @Parameter(schema = @Schema(allowableValues = {"HOME_TOP", "PARTNERS_LIST", "STORE_TOP", "POINTS_TOP"}))
      @RequestParam(required = false) String placement,
      @Parameter(description = "0 to 10000 (default 0)") @RequestParam(required = false) Integer offset,
      @Parameter(description = "1 to 100 (default 20)") @RequestParam(required = false) Integer limit) {
    return ads.list(id(actor), sid(actor), status, placement, offset, limit);
  }

  @GetMapping("/api/v1/admin/ads/campaigns/{campaignId}")
  @Operation(operationId = "adminAdCampaign", summary = "Read one ad campaign",
      description = "404 AD_CAMPAIGN_NOT_FOUND.")
  public AdCampaignView adminAdCampaign(JwtAuthenticationToken actor, @PathVariable UUID campaignId) {
    return ads.campaign(id(actor), sid(actor), campaignId);
  }

  @PostMapping("/api/v1/admin/ads/campaigns")
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(operationId = "createAdCampaign", summary = "Create an ad campaign",
      description = "Created ACTIVE but shown only once its image is uploaded. Retrying with the same requestId"
          + " returns the campaign already created." + CAMPAIGN_RULES)
  public AdCampaignView createAdCampaign(
      JwtAuthenticationToken actor, @Valid @RequestBody CreateAdCampaignRequest body) {
    return ads.create(id(actor), sid(actor), body);
  }

  @PutMapping("/api/v1/admin/ads/campaigns/{campaignId}")
  @Operation(operationId = "updateAdCampaign", summary = "Edit an ad campaign",
      description = "Replaces every field except the image and the status. 404 AD_CAMPAIGN_NOT_FOUND; 409"
          + " AD_CAMPAIGN_ARCHIVED." + CAMPAIGN_RULES)
  public AdCampaignView updateAdCampaign(
      JwtAuthenticationToken actor, @PathVariable UUID campaignId,
      @Valid @RequestBody UpdateAdCampaignRequest body) {
    return ads.update(id(actor), sid(actor), campaignId, body);
  }

  @PutMapping("/api/v1/admin/ads/campaigns/{campaignId}/status")
  @Operation(operationId = "setAdCampaignStatus", summary = "Pause, resume or archive an ad campaign",
      description = "ACTIVE resumes, PAUSED pauses, ARCHIVED is final. Asking for the current status changes"
          + " nothing. 400 INVALID_AD_STATUS; 404 AD_CAMPAIGN_NOT_FOUND; 409 AD_CAMPAIGN_ARCHIVED.")
  public AdCampaignView setAdCampaignStatus(
      JwtAuthenticationToken actor, @PathVariable UUID campaignId,
      @Valid @RequestBody AdCampaignStatusRequest body) {
    return ads.setStatus(id(actor), sid(actor), campaignId, body.status());
  }

  @PutMapping(path = "/api/v1/admin/ads/campaigns/{campaignId}/image", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @Operation(operationId = "uploadAdCampaignImage", summary = "Upload or replace an ad campaign's image",
      description = "Multipart part 'file': JPEG or PNG up to 2 MB; stored re-encoded as JPEG (at most 1200 px on"
          + " the long side) without metadata. 400 IMAGE_TOO_LARGE, IMAGE_TYPE_NOT_ALLOWED or IMAGE_UNREADABLE;"
          + " 404 AD_CAMPAIGN_NOT_FOUND; 409 AD_CAMPAIGN_ARCHIVED, or IMAGE_UPLOAD_IN_PROGRESS while another upload"
          + " of this administrator runs; 413 IMAGE_TOO_LARGE above the request limit; 502 IMAGE_STORAGE_FAILED;"
          + " 503 IMAGE_STORAGE_NOT_CONFIGURED or IMAGE_PROCESSING_BUSY. A refused call keeps the previous image.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "413", description = "IMAGE_TOO_LARGE: over the request limit",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "502", description = "IMAGE_STORAGE_FAILED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "503", description = "IMAGE_STORAGE_NOT_CONFIGURED or IMAGE_PROCESSING_BUSY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public AdCampaignView uploadAdCampaignImage(
      JwtAuthenticationToken actor, @PathVariable UUID campaignId, @RequestPart("file") MultipartFile file) {
    byte[] bytes;
    try {
      bytes = file.getBytes();
    } catch (IOException e) {
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "IMAGE_UNREADABLE");
    }
    return ads.uploadImage(id(actor), sid(actor), campaignId, bytes);
  }

  @GetMapping("/api/v1/admin/ads/campaigns/{campaignId}/stats")
  @Operation(operationId = "adCampaignStats", summary = "Views and clicks of an ad campaign",
      description = "Totals, totals per place and the counts of each day and place with at least one event, between"
          + " from and to (YYYY-MM-DD, Asia/Damascus days, both included, at most 366 days). Defaults: to today,"
          + " from 29 days before to. 400 INVALID_DATE_RANGE; 404 AD_CAMPAIGN_NOT_FOUND.")
  public AdCampaignStats adCampaignStats(
      JwtAuthenticationToken actor, @PathVariable UUID campaignId,
      @Parameter(description = "YYYY-MM-DD", schema = @Schema(format = "date"))
      @RequestParam(required = false) String from,
      @Parameter(description = "YYYY-MM-DD", schema = @Schema(format = "date"))
      @RequestParam(required = false) String to) {
    return ads.stats(id(actor), sid(actor), campaignId, from, to);
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
