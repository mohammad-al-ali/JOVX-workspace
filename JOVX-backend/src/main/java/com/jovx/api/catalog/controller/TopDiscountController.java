package com.jovx.api.catalog.controller;

import com.jovx.api.catalog.dto.CatalogDtos.TopDiscountList;
import com.jovx.api.catalog.model.TopDiscounts;
import com.jovx.api.catalog.service.TopDiscountService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Public (members and guests): the Home "Biggest discounts" list. */
@RestController
@Profile("local-postgres")
public class TopDiscountController {
  private final TopDiscountService discounts;

  public TopDiscountController(TopDiscountService discounts) {
    this.discounts = discounts;
  }

  @GetMapping("/api/v1/public/home/top-discounts")
  @Operation(summary = "Home: biggest discounts",
      description = "Public. Up to " + TopDiscounts.SLOTS + " products, already ranked: show them as they are, biggest discount first."
          + " Only visible products (never one whose tracked stock is zero) at or above the minimum percent (5 by default) count, and each partner"
          + " appears once, with its biggest discount. " + TopDiscounts.TOP_SLOTS + " places are fixed for the partners"
          + " with the biggest discounts; the other " + TopDiscounts.TURN_SLOTS + " go in daily turns to all the remaining"
          + " partners until every one had a turn, then the turns start again, so the list is the same for everyone during"
          + " one day (Syria time) while the offers do not change."
          + " Partners of cityId come first and places that city cannot fill go to partners of other cities."
          + " Changes to products, stores and partners normally show at once; the answer is never older than the cache expiry (one hour by default)."
          + " 400 INVALID_QUERY when limit is outside 1-" + TopDiscounts.SLOTS + ".")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "400", description = "INVALID_QUERY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = "#/components/schemas/ApiError")))
  public TopDiscountList topDiscounts(
      @Parameter(description = "The member's city; without it, or when it has no offers, every city counts.")
      @RequestParam(required = false) UUID cityId,
      @Parameter(description = "1 to " + TopDiscounts.SLOTS + " (default " + TopDiscounts.SLOTS + "): the first places of the same list.")
      @RequestParam(required = false) Integer limit) {
    return discounts.topDiscounts(cityId, limit);
  }
}
