package com.jovx.api.ratings.controller;

import com.jovx.api.ratings.dto.RatingDtos.*;
import com.jovx.api.ratings.service.RatingAdministrationService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('partner.rating.manage')")
public class AdminRatingController {
  private static final String RATINGS = "/api/v1/admin/partner-ratings";
  private static final String REASONS = "/api/v1/admin/rating-reasons";
  private final RatingAdministrationService ratings;

  public AdminRatingController(RatingAdministrationService ratings) {
    this.ratings = ratings;
  }

  @GetMapping(RATINGS)
  @Operation(operationId = "adminPartnerRatings", summary = "List partner ratings, hidden ones included",
      description = "Newest change first, optionally of one partner and/or in one status. 400 INVALID_QUERY for a bad"
          + " status, offset, limit or id.")
  public AdminRatingPage adminPartnerRatings(
      JwtAuthenticationToken a,
      @RequestParam(required = false) UUID partnerId,
      @Parameter(description = "VISIBLE or HIDDEN; both when absent") @RequestParam(required = false) String status,
      @Parameter(description = "0 to 10000 (default 0)") @RequestParam(required = false) Integer offset,
      @Parameter(description = "1 to 50 (default 20)") @RequestParam(required = false) Integer limit) {
    return ratings.list(id(a), sid(a), partnerId, status, offset, limit);
  }

  @PostMapping(RATINGS + "/{id}/hide")
  @Operation(operationId = "hidePartnerRating", summary = "Hide a rating",
      description = "It leaves the partner's average, count, distribution and the public and partner lists at once;"
          + " who, when and why are recorded. Hiding a hidden rating returns it unchanged (the first reason stays)."
          + " reason: one line, up to 200 characters once trimmed. 400 INVALID_REQUEST; 404 RATING_NOT_FOUND.")
  public AdminRatingView hidePartnerRating(
      JwtAuthenticationToken a, @PathVariable UUID id, @Valid @RequestBody HideRatingRequest body) {
    return ratings.hide(id(a), sid(a), id, body);
  }

  @PostMapping(RATINGS + "/{id}/restore")
  @Operation(operationId = "restorePartnerRating", summary = "Show a hidden rating again",
      description = "Recorded like hiding. Restoring a visible rating returns it unchanged. 404 RATING_NOT_FOUND.")
  public AdminRatingView restorePartnerRating(JwtAuthenticationToken a, @PathVariable UUID id) {
    return ratings.restore(id(a), sid(a), id);
  }

  @GetMapping(REASONS)
  @Operation(operationId = "adminRatingReasons", summary = "Every rating reason, switched off ones included",
      description = "In display order (sortOrder, then id).")
  public List<RatingReasonView> adminRatingReasons(JwtAuthenticationToken a) {
    return ratings.reasons(id(a), sid(a));
  }

  @PostMapping(REASONS)
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(operationId = "createRatingReason", summary = "Add a rating reason",
      description = "Active at once. A label that already exists returns that reason unchanged, so a retry adds"
          + " nothing (switch a reason back on with PUT). label: one line, up to 60 characters once trimmed;"
          + " sortOrder 0 to 10000, after the last reason when absent. 400 INVALID_REQUEST.")
  public RatingReasonView createRatingReason(
      JwtAuthenticationToken a, @Valid @RequestBody CreateRatingReasonRequest body) {
    return ratings.createReason(id(a), sid(a), body);
  }

  @PutMapping(REASONS + "/{id}")
  @Operation(operationId = "updateRatingReason", summary = "Rename, reorder, switch a rating reason off or on",
      description = "Reasons are never deleted. A switched-off reason cannot be chosen for a new or changed rating"
          + " (UNKNOWN_REASON), but ratings that have it keep showing its label. 400 INVALID_REQUEST or"
          + " INVALID_QUERY (malformed id); 404 REASON_NOT_FOUND; 409 REASON_LABEL_TAKEN.")
  public RatingReasonView updateRatingReason(
      JwtAuthenticationToken a, @PathVariable UUID id, @Valid @RequestBody UpdateRatingReasonRequest body) {
    return ratings.updateReason(id(a), sid(a), id, body);
  }

  @PutMapping(REASONS + "/order")
  @Operation(operationId = "reorderRatingReasons", summary = "Put every rating reason in a new order at once",
      description = "ids: every reason id exactly once, switched-off ones included, in the new order; sortOrder"
          + " becomes 10, 20, 30... in that order, in one transaction. Answers the reasons in their new order."
          + " Repeating it changes nothing. 400 INVALID_REQUEST when an id is missing, repeated or unknown.")
  public List<RatingReasonView> reorderRatingReasons(
      JwtAuthenticationToken a, @Valid @RequestBody ReorderRatingReasonsRequest body) {
    return ratings.reorderReasons(id(a), sid(a), body);
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
