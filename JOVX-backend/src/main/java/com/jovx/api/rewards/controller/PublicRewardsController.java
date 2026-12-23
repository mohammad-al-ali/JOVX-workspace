package com.jovx.api.rewards.controller;

import com.jovx.api.rewards.dto.RewardDtos.*;
import com.jovx.api.rewards.service.PublicRewardsService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/** The points store as guests, members and family members see it (owner decisions 2026-12-18). */
@RestController
@Profile("local-postgres")
public class PublicRewardsController {
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private final PublicRewardsService rewards;

  public PublicRewardsController(PublicRewardsService rewards) {
    this.rewards = rewards;
  }

  @GetMapping("/api/v1/public/rewards/products")
  @Operation(operationId = "publicRewardProducts", summary = "The points store's products",
      description = "Public. Published products with at least one piece left, newest first. A hidden product or one"
          + " with no piece left is not listed. Each item gives the price in points, the pickup place (free text) and"
          + " the months a reservation stays collectable. A product with no picture yet is still listed, with imageUrl"
          + " null (the app shows a placeholder). 400 INVALID_QUERY for offset outside 0-10000 or limit"
          + " outside 1-100.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "400", description = "INVALID_QUERY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public PublicRewardPage publicRewardProducts(
      @Parameter(description = "0 to 10000 (default 0)") @RequestParam(required = false) Integer offset,
      @Parameter(description = "1 to 100 (default 20)") @RequestParam(required = false) Integer limit) {
    return rewards.products(offset, limit);
  }

  @GetMapping("/api/v1/public/rewards/products/{productId}")
  @Operation(operationId = "publicRewardProduct", summary = "One points store product",
      description = "Public. 404 REWARD_PRODUCT_NOT_FOUND for an unknown product, a hidden one, or one with no piece"
          + " left.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "404", description = "REWARD_PRODUCT_NOT_FOUND",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public PublicRewardProduct publicRewardProduct(@PathVariable UUID productId) {
    return rewards.product(productId);
  }

  /** Development storage only; online images are served by the storage provider. */
  @GetMapping("/api/v1/public/images/rewards/{productId}/{file}")
  public ResponseEntity<byte[]> rewardImage(@PathVariable String productId, @PathVariable String file) {
    return rewards.localImage("rewards/" + productId + "/" + file)
        .map(bytes -> ResponseEntity.ok().contentType(MediaType.IMAGE_JPEG)
            .cacheControl(CacheControl.maxAge(java.time.Duration.ofDays(365)).cachePublic()).body(bytes))
        .orElseGet(() -> ResponseEntity.notFound().build());
  }
}
