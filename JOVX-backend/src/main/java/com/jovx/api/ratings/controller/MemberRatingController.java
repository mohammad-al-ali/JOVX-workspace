package com.jovx.api.ratings.controller;

import com.jovx.api.ratings.dto.RatingDtos.MemberRatingView;
import com.jovx.api.ratings.dto.RatingDtos.RateRequest;
import com.jovx.api.ratings.service.MemberRatingService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/** Each MEMBER and each FAMILY_MEMBER account has its own rating of a partner (owner decision 2026-12-04). */
@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('MEMBER') or hasRole('FAMILY_MEMBER')")
public class MemberRatingController {
  private static final String RATING = "/api/v1/member/partners/{partnerId}/rating";
  private final MemberRatingService ratings;

  public MemberRatingController(MemberRatingService ratings) {
    this.ratings = ratings;
  }

  @GetMapping(RATING)
  @Operation(operationId = "getMyPartnerRating", summary = "The signed-in account's rating of a partner",
      description = "The account's own rating, also of a partner that is no longer active. Without one: 404"
          + " RATING_NOT_FOUND for an active partner (show an empty form), 404 PARTNER_NOT_FOUND for an unknown"
          + " partner or one that is not active. 400 INVALID_QUERY for a malformed id.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "404", description = "RATING_NOT_FOUND or PARTNER_NOT_FOUND",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = "#/components/schemas/ApiError")))
  public MemberRatingView getMyPartnerRating(JwtAuthenticationToken a, @PathVariable UUID partnerId) {
    return ratings.mine(id(a), sid(a), role(a), partnerId);
  }

  @PutMapping(RATING)
  @Operation(operationId = "ratePartner", summary = "Rate a partner, or change the account's rating",
      description = "One rating per account and partner, public at once with the account's name; it can be changed"
          + " but not deleted. stars 1 to 5; reasonId from GET /public/rating-reasons, required for 3 stars or"
          + " fewer. Sending the stored rating again changes nothing, so a retry is safe. The partner is notified"
          + " (PARTNER_RATED) of a new rating and of changed stars, not of a changed reason. A rating administration"
          + " hid stays hidden when changed. Every real write (first rating or change, all partners together) takes"
          + " one of 20 places per account and hour; then 429 RATE_LIMITED with Retry-After (a re-sent identical"
          + " rating uses none). 400 INVALID_STARS, REASON_REQUIRED, UNKNOWN_REASON (unknown or no longer offered),"
          + " INVALID_REQUEST (malformed body) or INVALID_QUERY (malformed id); 404 PARTNER_NOT_FOUND for an unknown"
          + " partner, and for one that is not active when the account has not rated it; 409 PARTNER_NOT_ACTIVE"
          + " when the account already rated a partner that is no longer active.")
  @ApiResponse(responseCode = "200", description = "The saved rating", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "400", description = "INVALID_STARS, REASON_REQUIRED, UNKNOWN_REASON, INVALID_REQUEST",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = "#/components/schemas/ApiError")))
  @ApiResponse(responseCode = "404", description = "PARTNER_NOT_FOUND",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = "#/components/schemas/ApiError")))
  @ApiResponse(responseCode = "409", description = "PARTNER_NOT_ACTIVE",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = "#/components/schemas/ApiError")))
  @ApiResponse(responseCode = "429", description = "RATE_LIMITED (Retry-After: seconds)",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = "#/components/schemas/ApiError")))
  public MemberRatingView ratePartner(
      JwtAuthenticationToken a, @PathVariable UUID partnerId, @RequestBody RateRequest body) {
    return ratings.rate(id(a), sid(a), role(a), partnerId, body);
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }

  private static String role(JwtAuthenticationToken a) {
    return a.getToken().getClaimAsString("role");
  }
}
