package com.jovx.api.ratings.controller;

import com.jovx.api.ratings.dto.RatingDtos.PartnerRatingPage;
import com.jovx.api.ratings.dto.RatingDtos.PublicRatingReason;
import com.jovx.api.ratings.service.RatingReadService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import java.util.List;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.web.bind.annotation.*;

/** Public, like the stores list (owner decision 2026-12-04): a rating shows the rater's name. */
@RestController
@Profile("local-postgres")
public class PublicRatingController {
  private final RatingReadService ratings;

  public PublicRatingController(RatingReadService ratings) {
    this.ratings = ratings;
  }

  @GetMapping("/api/v1/public/partners/{partnerId}/ratings")
  @Operation(operationId = "publicPartnerRatings", summary = "A partner's ratings",
      description = "Public. The partner's visible ratings (hidden ones count nowhere): average stars to one decimal"
          + " (null while there is none), count, how many gave each number of stars (1 to 5), and a page of"
          + " ratings, newest change first, each with the rater's name, the stars and the reason's label (null"
          + " without one). partnerId is the one of /public/stores items. 400 INVALID_QUERY for a bad offset, limit"
          + " or id; 404 PARTNER_NOT_FOUND for an unknown partner or one that is not active.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "400", description = "INVALID_QUERY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = "#/components/schemas/ApiError")))
  @ApiResponse(responseCode = "404", description = "PARTNER_NOT_FOUND",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = "#/components/schemas/ApiError")))
  public PartnerRatingPage publicPartnerRatings(
      @PathVariable UUID partnerId,
      @Parameter(description = "0 to 10000 (default 0)") @RequestParam(required = false) Integer offset,
      @Parameter(description = "1 to 50 (default 20)") @RequestParam(required = false) Integer limit) {
    return ratings.publicRatings(partnerId, offset, limit);
  }

  @GetMapping("/api/v1/public/rating-reasons")
  @Operation(operationId = "publicRatingReasons", summary = "Reasons a member may give with a rating",
      description = "Public. The active reasons, in display order. A reason is required for 3 stars or fewer and"
          + " optional for 4 or 5.")
  public List<PublicRatingReason> publicRatingReasons() {
    return ratings.reasons();
  }
}
