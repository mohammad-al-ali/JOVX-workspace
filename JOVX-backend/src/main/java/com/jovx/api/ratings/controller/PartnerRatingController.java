package com.jovx.api.ratings.controller;

import com.jovx.api.ratings.dto.RatingDtos.PartnerRatingPage;
import com.jovx.api.ratings.service.RatingReadService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('PARTNER')")
public class PartnerRatingController {
  private final RatingReadService ratings;

  public PartnerRatingController(RatingReadService ratings) {
    this.ratings = ratings;
  }

  @GetMapping("/api/v1/partner/ratings")
  @Operation(operationId = "partnerOwnRatings", summary = "The signed-in partner owner's ratings",
      description = "The same view as the public one: visible ratings only, summary and a page, newest change"
          + " first. 400 INVALID_QUERY for a bad offset or limit; 404 PARTNER_NOT_FOUND.")
  public PartnerRatingPage partnerOwnRatings(
      JwtAuthenticationToken a,
      @Parameter(description = "0 to 10000 (default 0)") @RequestParam(required = false) Integer offset,
      @Parameter(description = "1 to 50 (default 20)") @RequestParam(required = false) Integer limit) {
    return ratings.partnerRatings(UUID.fromString(a.getName()), UUID.fromString(a.getToken().getClaimAsString("sid")),
        offset, limit);
  }
}
