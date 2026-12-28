package com.jovx.api.rewards.controller;

import com.jovx.api.rewards.dto.RewardDtos.*;
import com.jovx.api.rewards.service.RewardAdministrationService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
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

/** Administration of the points store: SUPER_ADMIN, or ADMIN with rewards.manage. */
@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('rewards.manage')")
public class RewardAdministrationController {
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private static final String PRODUCT_RULES = " name: 1-120 characters once trimmed, one line (400"
      + " INVALID_REWARD_NAME); description: optional, up to 1000 (400 INVALID_REWARD_DESCRIPTION); pointsPrice: 1 to"
      + " 1000000000 (400 INVALID_REWARD_PRICE); stock: the quantity still available, 0 to 1000000 (400"
      + " INVALID_REWARD_STOCK); pickupPlace: 1-300 characters once trimmed, one line, free text (400"
      + " INVALID_PICKUP_PLACE); pickupMonths: 1 to 60 months, counted from the Damascus day of each reservation (400"
      + " INVALID_PICKUP_MONTHS).";
  private final RewardAdministrationService rewards;

  public RewardAdministrationController(RewardAdministrationService rewards) {
    this.rewards = rewards;
  }

  @GetMapping("/api/v1/admin/rewards/products")
  @Operation(operationId = "adminRewardProducts", summary = "List points store products",
      description = "Newest first, hidden products and those with no stock included. 400 INVALID_REWARD_VISIBILITY,"
          + " or INVALID_QUERY for offset outside 0-10000 or limit outside 1-100.")
  public AdminRewardProductPage adminRewardProducts(
      JwtAuthenticationToken actor,
      @Parameter(schema = @Schema(allowableValues = {"PUBLISHED", "HIDDEN"}))
      @RequestParam(required = false) String visibility,
      @Parameter(description = "Part of the product name, any letter case") @RequestParam(required = false) String search,
      @Parameter(description = "0 to 10000 (default 0)") @RequestParam(required = false) Integer offset,
      @Parameter(description = "1 to 100 (default 20)") @RequestParam(required = false) Integer limit) {
    return rewards.products(id(actor), sid(actor), visibility, search, offset, limit);
  }

  @GetMapping("/api/v1/admin/rewards/products/{productId}")
  @Operation(operationId = "adminRewardProduct", summary = "Read one points store product",
      description = "404 REWARD_PRODUCT_NOT_FOUND.")
  public AdminRewardProductView adminRewardProduct(JwtAuthenticationToken actor, @PathVariable UUID productId) {
    return rewards.product(id(actor), sid(actor), productId);
  }

  @PostMapping("/api/v1/admin/rewards/products")
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(operationId = "createRewardProduct", summary = "Create a points store product",
      description = "pickupMonths omitted means 3. The picture is uploaded afterwards. Retrying with the same requestId"
          + " returns the product already created. 400 INVALID_REWARD_VISIBILITY." + PRODUCT_RULES)
  public AdminRewardProductView createRewardProduct(
      JwtAuthenticationToken actor, @Valid @RequestBody CreateRewardProductRequest body) {
    return rewards.create(id(actor), sid(actor), body);
  }

  @PutMapping("/api/v1/admin/rewards/products/{productId}")
  @Operation(operationId = "updateRewardProduct", summary = "Edit a points store product",
      description = "Replaces every field except the picture and the visibility. stock is the final quantity available"
          + " to reserve, and expectedStock is the stock the administrator saw when opening the product: if it no"
          + " longer matches (a reservation came in meanwhile) nothing is saved and the answer is 409"
          + " REWARD_STOCK_CHANGED, so reload the product and edit again. The change is audited with the old and the"
          + " new value. Reservations already made keep the name, price, pickup place and deadline they froze. 404"
          + " REWARD_PRODUCT_NOT_FOUND." + PRODUCT_RULES)
  public AdminRewardProductView updateRewardProduct(
      JwtAuthenticationToken actor, @PathVariable UUID productId, @Valid @RequestBody UpdateRewardProductRequest body) {
    return rewards.update(id(actor), sid(actor), productId, body);
  }

  @PutMapping("/api/v1/admin/rewards/products/{productId}/visibility")
  @Operation(operationId = "setRewardProductVisibility", summary = "Show or hide a points store product",
      description = "HIDDEN removes it from the public list and refuses new reservations; reservations already made"
          + " stay valid. Asking for the current visibility changes nothing. 400 INVALID_REWARD_VISIBILITY; 404"
          + " REWARD_PRODUCT_NOT_FOUND.")
  public AdminRewardProductView setRewardProductVisibility(
      JwtAuthenticationToken actor, @PathVariable UUID productId, @Valid @RequestBody RewardVisibilityRequest body) {
    return rewards.setVisibility(id(actor), sid(actor), productId, body.visibility());
  }

  @PutMapping(path = "/api/v1/admin/rewards/products/{productId}/image", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @Operation(operationId = "uploadRewardProductImage", summary = "Upload or replace a points store product's image",
      description = "Multipart part 'file': JPEG or PNG up to 2 MB; stored re-encoded as JPEG (at most 1200 px on"
          + " the long side) without metadata. 400 IMAGE_TOO_LARGE, IMAGE_TYPE_NOT_ALLOWED or IMAGE_UNREADABLE;"
          + " 404 REWARD_PRODUCT_NOT_FOUND; 409 IMAGE_UPLOAD_IN_PROGRESS while another upload of this administrator"
          + " runs; 413 IMAGE_TOO_LARGE above the request limit; 502 IMAGE_STORAGE_FAILED; 503"
          + " IMAGE_STORAGE_NOT_CONFIGURED or IMAGE_PROCESSING_BUSY. A refused call keeps the previous image.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "413", description = "IMAGE_TOO_LARGE: over the request limit",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "502", description = "IMAGE_STORAGE_FAILED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "503", description = "IMAGE_STORAGE_NOT_CONFIGURED or IMAGE_PROCESSING_BUSY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public AdminRewardProductView uploadRewardProductImage(
      JwtAuthenticationToken actor, @PathVariable UUID productId, @RequestPart("file") MultipartFile file) {
    byte[] bytes;
    try {
      bytes = file.getBytes();
    } catch (IOException e) {
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "IMAGE_UNREADABLE");
    }
    return rewards.uploadImage(id(actor), sid(actor), productId, bytes);
  }

  @GetMapping("/api/v1/admin/rewards/reservations")
  @Operation(operationId = "adminRewardReservations", summary = "The points store's operations log",
      description = "Newest first. Filters, all optional: status; productId; memberId (an account id); search (part of a"
          + " member's name or phone, at most 50 matching accounts); deadlineFrom and deadlineTo (YYYY-MM-DD Damascus"
          + " days, both included, compared with the reservation's last day to collect). Each item shows who"
          + " delivered it and when, and who cancelled it and why. 400 INVALID_REWARD_STATUS, INVALID_DATE_RANGE, or"
          + " INVALID_QUERY for offset outside 0-10000 or limit outside 1-100.")
  public AdminReservationPage adminRewardReservations(
      JwtAuthenticationToken actor,
      @Parameter(schema = @Schema(allowableValues = {"READY", "DELIVERED", "EXPIRED", "CANCELLED"}))
      @RequestParam(required = false) String status,
      @RequestParam(required = false) UUID productId,
      @RequestParam(required = false) UUID memberId,
      @Parameter(description = "Part of a member's name, or at least 3 digits of the phone")
      @RequestParam(required = false) String search,
      @Parameter(description = "YYYY-MM-DD", schema = @Schema(format = "date"))
      @RequestParam(required = false) String deadlineFrom,
      @Parameter(description = "YYYY-MM-DD", schema = @Schema(format = "date"))
      @RequestParam(required = false) String deadlineTo,
      @Parameter(description = "0 to 10000 (default 0)") @RequestParam(required = false) Integer offset,
      @Parameter(description = "1 to 100 (default 20)") @RequestParam(required = false) Integer limit) {
    return rewards.reservations(id(actor), sid(actor), status, productId, memberId, search, deadlineFrom, deadlineTo,
        offset, limit);
  }

  @GetMapping("/api/v1/admin/rewards/reservations/{reservationId}")
  @Operation(operationId = "adminRewardReservation", summary = "Read one reservation",
      description = "404 REWARD_RESERVATION_NOT_FOUND.")
  public AdminReservationView adminRewardReservation(JwtAuthenticationToken actor, @PathVariable UUID reservationId) {
    return rewards.reservation(id(actor), sid(actor), reservationId);
  }

  @PostMapping("/api/v1/admin/rewards/reservations/{reservationId}/cancellation")
  @Operation(operationId = "cancelRewardReservation", summary = "Cancel a READY reservation",
      description = "Administration only, with a mandatory reason (1 to 300 characters once trimmed) that the member"
          + " reads, in the reservation and in the notice. The points go back to the member, the piece goes back to"
          + " the stock, the change is audited and the member is notified."
          + " Repeating it on a cancelled reservation changes nothing. 400 INVALID_CANCEL_REASON; 404"
          + " REWARD_RESERVATION_NOT_FOUND; 409 REWARD_ALREADY_DELIVERED, REWARD_EXPIRED, or REWARD_DEADLINE_PASSED"
          + " (past its last day: it is expired and expiry returns no points).")
  public AdminReservationView cancelRewardReservation(
      JwtAuthenticationToken actor, @PathVariable UUID reservationId, @Valid @RequestBody CancelReservationRequest body) {
    return rewards.cancel(id(actor), sid(actor), reservationId, body.reason());
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
