package com.jovx.api.rewards.controller;

import com.jovx.api.rewards.dto.RewardDtos.*;
import com.jovx.api.rewards.service.RewardReservationService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/** The card holder's reservations in the points store. A family account sees the products but cannot reserve. */
@RestController
@Profile("local-postgres")
public class MemberRewardsController {
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private final RewardReservationService reservations;

  public MemberRewardsController(RewardReservationService reservations) {
    this.reservations = reservations;
  }

  @PostMapping("/api/v1/member/rewards/reservations")
  @PreAuthorize("hasRole('MEMBER') or hasRole('FAMILY_MEMBER')")
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(operationId = "reserveReward", summary = "Reserve one piece of a points store product",
      description = "Only the card holder (MEMBER) reserves; a family account gets 403 REWARD_FAMILY_NOT_ALLOWED. One"
          + " call is exactly one piece, with no limit on how many reservations a member makes. The points are debited"
          + " and the piece taken in one transaction. The reservation freezes the product name, the points paid, the"
          + " pickup place and the last day to collect (the Damascus day of the reservation plus the product's months,"
          + " ending at the end of that day); later edits to the product change nothing. Retrying with the same"
          + " requestId returns the reservation already made. 404 REWARD_PRODUCT_NOT_FOUND (unknown or hidden);"
          + " 409 REWARD_OUT_OF_STOCK, INSUFFICIENT_POINTS, MEMBERSHIP_EXPIRED (the term ended), CARD_NOT_ACTIVE, or"
          + " REQUEST_ID_REUSED (the same requestId for another product).")
  @ApiResponse(responseCode = "201", description = "Reserved (or the reservation this requestId already made)",
      useReturnTypeSchema = true)
  @ApiResponse(responseCode = "403", description = "REWARD_FAMILY_NOT_ALLOWED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "404", description = "REWARD_PRODUCT_NOT_FOUND",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "409",
      description = "REWARD_OUT_OF_STOCK, INSUFFICIENT_POINTS, MEMBERSHIP_EXPIRED, CARD_NOT_ACTIVE, REQUEST_ID_REUSED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public RewardReservationView reserveReward(JwtAuthenticationToken actor, @Valid @RequestBody ReserveRequest body) {
    return reservations.reserve(id(actor), sid(actor), role(actor), body);
  }

  @GetMapping("/api/v1/member/rewards/reservations")
  @PreAuthorize("hasRole('MEMBER')")
  @Operation(operationId = "myRewardReservations", summary = "The card holder's own reservations",
      description = "Newest first, paged, every state (READY, DELIVERED, EXPIRED, CANCELLED) unless status is given."
          + " A reservation cancelled by administration carries its reason (cancelReason)."
          + " 400 INVALID_REWARD_STATUS, or INVALID_QUERY for offset outside 0-10000 or limit outside 1-100.")
  public RewardReservationPage myRewardReservations(
      JwtAuthenticationToken actor,
      @Parameter(schema = @Schema(allowableValues = {"READY", "DELIVERED", "EXPIRED", "CANCELLED"}))
      @RequestParam(required = false) String status,
      @Parameter(description = "0 to 10000 (default 0)") @RequestParam(required = false) Integer offset,
      @Parameter(description = "1 to 100 (default 20)") @RequestParam(required = false) Integer limit) {
    return reservations.mine(id(actor), sid(actor), status, offset, limit);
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
