package com.jovx.api.catalog.controller;

import com.jovx.api.catalog.dto.CatalogDtos.TopDiscountList;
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
      description = "Public. Up to 8 products in display order, already ranked: show them as they are."
          + " Ranked by discount percent (ties: the larger saving); only visible, in-stock products at or above"
          + " the minimum percent (5 by default); at most one product per partner; categories take daily turns,"
          + " so the order is the same for everyone during one day (Syria time) while the offers do not change."
          + " Offers of cityId come first and slots that city cannot fill come from other cities."
          + " Changes to products, stores and partners normally show at once; the answer is never older than the cache expiry (one hour by default). 400 INVALID_QUERY when limit is outside 1-8.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "400", description = "INVALID_QUERY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = "#/components/schemas/ApiError")))
  public TopDiscountList topDiscounts(
      @Parameter(description = "The member's city; without it, or when it has no offers, every city counts.")
      @RequestParam(required = false) UUID cityId,
      @Parameter(description = "1 to 8 (default 8): the first slots of the same list.")
      @RequestParam(required = false) Integer limit) {
    return discounts.topDiscounts(cityId, limit);
  }
}
