package com.jovx.api.rewards.controller;

import com.jovx.api.rewards.dto.RewardDtos.*;
import com.jovx.api.rewards.service.RewardPickupService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/** Hand-over of points store reservations: SUPER_ADMIN, or ADMIN with rewards.handover. */
@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('rewards.handover')")
public class RewardPickupController {
  private final RewardPickupService pickups;

  public RewardPickupController(RewardPickupService pickups) {
    this.pickups = pickups;
  }

  @PostMapping("/api/v1/admin/rewards/pickups/scans")
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(operationId = "scanRewardPickup", summary = "Scan a member to hand over reservations",
      description = "code is the member app's code (JX2. or JX3.) or the printed card's code. Only the card holder's own"
          + " code works: a code presented by a family account is 403 REWARD_FAMILY_CODE_NOT_ALLOWED. An unknown, used"
          + " or expired code or an unknown card is 400 MEMBER_SCAN_INVALID; a member whose term ended is 409"
          + " MEMBERSHIP_EXPIRED and one whose card is not active 409 CARD_NOT_ACTIVE. The answer lists the member's"
          + " READY reservations that can still be collected and a scanId that is good for 5 minutes for the staff"
          + " account that scanned: each delivery carries it.")
  public PickupScanView scanRewardPickup(JwtAuthenticationToken actor, @Valid @RequestBody PickupScanRequest body) {
    return pickups.scan(id(actor), sid(actor), body);
  }

  @PostMapping("/api/v1/admin/rewards/pickups/{scanId}/deliveries")
  @Operation(operationId = "deliverRewardReservation", summary = "Confirm the delivery of one reservation",
      description = "Closes the READY reservation as DELIVERED with the staff account, the time and the method (QR or"
          + " CARD) of the scan; no points or stock change. Repeating the call for the reservation this scan already"
          + " delivered answers it again. 404 SCAN_NOT_FOUND (unknown, or another staff account's) or"
          + " REWARD_RESERVATION_NOT_FOUND (unknown, or not this member's); 409 SCAN_EXPIRED, MEMBERSHIP_EXPIRED,"
          + " CARD_NOT_ACTIVE, REWARD_ALREADY_DELIVERED, REWARD_EXPIRED, REWARD_CANCELLED, or REWARD_DEADLINE_PASSED"
          + " (past its last day even if the expiry job has not run yet).")
  public AdminReservationView deliverRewardReservation(
      JwtAuthenticationToken actor, @PathVariable UUID scanId, @Valid @RequestBody DeliverRequest body) {
    return pickups.deliver(id(actor), sid(actor), scanId, body.reservationId());
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
