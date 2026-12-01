package com.jovx.api.membership.controller;

import static com.jovx.api.membership.controller.MembershipAdminController.id;
import static com.jovx.api.membership.controller.MembershipAdminController.sid;

import com.jovx.api.membership.dto.OfflineCodeDtos.*;
import com.jovx.api.membership.service.OfflineCodeService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import jakarta.validation.Valid;
import org.springframework.context.annotation.Profile;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/** The phone that shows the card code without a connection: enrolment and the report that keeps it alive. */
@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('MEMBER') or hasRole('FAMILY_MEMBER')")
public class OfflineCodeController {
  private static final String DEVICE = "/api/v1/member/offline-code/device";
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private static final String CODE_FORMAT =
      " The phone then shows, for every time step, the 42 characters \"JX3.\" + unpadded base64url of 28 bytes:"
          + " deviceId (8 bytes) + step (4 bytes, big-endian) + the first 16 bytes of HMAC-SHA256(secret,"
          + " ASCII \"JX3.\" + deviceId + step), where step = floor(Unix seconds / stepSeconds) on the server's"
          + " clock. A partner scans it like any other code (POST /partner/sales/scans); each code works once,"
          + " and after it only a later step is accepted.";
  private final OfflineCodeService service;

  public OfflineCodeController(OfflineCodeService service) {
    this.service = service;
  }

  @PutMapping(DEVICE)
  @Operation(operationId = "enrolOfflineDevice",
      summary = "Enrol this phone for card codes that work without a connection",
      description = "One phone per account: every call replaces the account's phone and answers a new secret,"
          + " this once; the earlier secret stops working. Send one call at a time, and after storing an answer"
          + " call the contact route with its deviceId: 409 OFFLINE_DEVICE_NOT_ENROLLED means a slower retry"
          + " replaced it, so enrol once more. A family"
          + " account enrols for the card holder's card. The enrolment ends when this sign-in is signed out or"
          + " replaced by a new sign-in, when the PIN changes, when the card is suspended and when the family"
          + " account is removed: enrol again after signing in. The account is notified"
          + " (OFFLINE_DEVICE_ENROLLED) unless installationId is the one it enrolled last." + CODE_FORMAT
          + " 404 MEMBER_NOT_FOUND; 409 MEMBERSHIP_EXPIRED or CARD_NOT_ACTIVE, both about the card holder;"
          + " 429 RATE_LIMITED after 10 enrolments of one sign-in in 24 hours; 503 OFFLINE_CODE_NOT_CONFIGURED.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "503", description = "OFFLINE_CODE_NOT_CONFIGURED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public EnrolledDevice enrol(JwtAuthenticationToken a, @Valid @RequestBody EnrolDeviceRequest body) {
    return service.enrol(id(a), sid(a), a.getToken().getClaimAsString("role"), body);
  }

  @PostMapping(DEVICE + "/contact")
  @Operation(operationId = "reportOfflineDevice", summary = "Report that the enrolled phone is online",
      description = "Call it whenever the app reaches the server. The codes then work until the new expiresAt"
          + " (7 days from now, or the end of the membership when that is earlier), and serverTime lets the app"
          + " correct its clock. Without a call the server refuses the phone's codes after expiresAt, whatever the"
          + " phone's clock says. 409 OFFLINE_DEVICE_NOT_ENROLLED when the account's phone is no longer this one,"
          + " was enrolled by another sign-in or its stored secret can no longer be read: enrol again. 404 MEMBER_NOT_FOUND; 409 MEMBERSHIP_EXPIRED or"
          + " CARD_NOT_ACTIVE; 429 RATE_LIMITED; 503 OFFLINE_CODE_NOT_CONFIGURED.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "503", description = "OFFLINE_CODE_NOT_CONFIGURED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public DeviceStatus contact(JwtAuthenticationToken a, @Valid @RequestBody DeviceContactRequest body) {
    return service.contact(id(a), sid(a), a.getToken().getClaimAsString("role"), body);
  }
}
