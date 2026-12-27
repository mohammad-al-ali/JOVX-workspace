package com.jovx.api.ads.controller;

import com.jovx.api.ads.dto.AdDtos.*;
import com.jovx.api.ads.service.AdAdministrationService;
import com.jovx.api.ads.service.PublicAdsService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import jakarta.validation.Valid;
import org.springframework.context.annotation.Profile;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/** Ads in the member app, readable by guests (owner decisions 2026-12-04). */
@RestController
@Profile("local-postgres")
public class PublicAdsController {
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private final PublicAdsService ads;
  private final AdAdministrationService administration;

  public PublicAdsController(PublicAdsService ads, AdAdministrationService administration) {
    this.ads = ads;
    this.administration = administration;
  }

  @GetMapping("/api/v1/public/ads")
  @Operation(operationId = "publicAds", summary = "Ads of one place in the member app",
      description = "Public. Up to 5 ads in display order: higher priority first; equal priorities take daily turns"
          + " (the same order for everyone during one Asia/Damascus day). HOME_TOP is shown as a carousel, the other"
          + " places one at a time. items is empty when the place is switched off or has no campaign in force: the"
          + " app then hides the place. A campaign is in force when it is active (not paused or archived), has its"
          + " image and now is between startsAt (included) and endsAt (excluded). PARTNER ads give the store to open"
          + " in destinationId and storeId; PRODUCT ads the product id and its store; an ad whose partner or product"
          + " is no longer shown to members is left out. POINTS_TOP is always empty here: signed-in members read it"
          + " from GET /api/v1/member/ads/points. 400 INVALID_PLACEMENT for a missing or unknown place.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "400", description = "INVALID_PLACEMENT",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public PublicAdList publicAds(
      @Parameter(description = "HOME_TOP, PARTNERS_LIST, STORE_TOP or POINTS_TOP",
          schema = @Schema(allowableValues = {"HOME_TOP", "PARTNERS_LIST", "STORE_TOP", "POINTS_TOP"}))
      @RequestParam(required = false) String placement) {
    return ads.ads(placement);
  }

  @PostMapping("/api/v1/public/ads/events")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(operationId = "recordAdEvent", summary = "Count one view or click of an ad",
      description = "Public, no personal data: only daily totals per campaign and place are kept. eventId is made by"
          + " the app once per event; sending it again (a retry) is accepted and counted once, for two days. Only a"
          + " campaign in force in that place, with the place switched on, is counted: otherwise 404 AD_NOT_IN_FORCE"
          + " (the app ignores it). 400 INVALID_PLACEMENT, INVALID_AD_EVENT (type not VIEW or CLICK) or"
          + " INVALID_REQUEST. 429 AD_EVENTS_RATE_LIMITED with Retry-After when one campaign, place and type passes"
          + " 600 counted events in a minute (shared by every caller).")
  @ApiResponse(responseCode = "204", description = "Counted, or already counted")
  @ApiResponse(responseCode = "400", description = "INVALID_PLACEMENT, INVALID_AD_EVENT or INVALID_REQUEST",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "404", description = "AD_NOT_IN_FORCE",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "429", description = "AD_EVENTS_RATE_LIMITED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public void recordAdEvent(@Valid @RequestBody AdEventRequest body) {
    ads.record(body);
  }

  /** Development storage only; online images are served by the storage provider. */
  @GetMapping("/api/v1/public/images/ads/{campaignId}/{file}")
  public ResponseEntity<byte[]> adImage(@PathVariable String campaignId, @PathVariable String file) {
    return administration.localImage("ads/" + campaignId + "/" + file)
        .map(bytes -> ResponseEntity.ok().contentType(MediaType.IMAGE_JPEG)
            .cacheControl(CacheControl.maxAge(java.time.Duration.ofDays(365)).cachePublic()).body(bytes))
        .orElseGet(() -> ResponseEntity.notFound().build());
  }
}
