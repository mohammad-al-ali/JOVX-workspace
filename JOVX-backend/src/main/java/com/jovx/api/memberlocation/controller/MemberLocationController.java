package com.jovx.api.memberlocation.controller;

import com.jovx.api.memberlocation.dto.LocationDtos.*;
import com.jovx.api.memberlocation.service.MemberLocationService;
import io.swagger.v3.oas.annotations.Operation;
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

@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('MEMBER')")
public class MemberLocationController {
  private static final String LOCATION = "/api/v1/member/location";
  /** The shared error schema, registered by the OpenAPI configuration. */
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private final MemberLocationService locations;

  public MemberLocationController(MemberLocationService locations) {
    this.locations = locations;
  }

  @GetMapping(LOCATION)
  @Operation(summary = "Read the signed-in member's saved location", description = "location is null when none is saved.")
  public MemberLocationView readMyLocation(JwtAuthenticationToken a) {
    return locations.read(id(a), sid(a));
  }

  @PutMapping(LOCATION)
  @Operation(summary = "Save the signed-in member's location, replacing the previous one",
      description = "Send it only after the member agreed (consent=true). Only the latest position is kept, rounded to"
          + " 4 decimals. capturedAt may be at most 10 minutes old and 2 minutes ahead of the server. A capturedAt"
          + " not newer than the stored one changes nothing and returns the stored location, so retries are safe."
          + " 10 changing saves per member per hour. 400 INVALID_REQUEST, LOCATION_CONSENT_REQUIRED,"
          + " LOCATION_COORDINATES_INVALID, LOCATION_ACCURACY_INVALID, LOCATION_CAPTURE_STALE or"
          + " LOCATION_CAPTURE_IN_FUTURE; 404 MEMBER_NOT_FOUND; 429 RATE_LIMITED with Retry-After.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "429", description = "RATE_LIMITED, with Retry-After",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public SavedLocationView saveMyLocation(JwtAuthenticationToken a, @Valid @RequestBody SaveLocationRequest body) {
    return locations.save(id(a), sid(a), body);
  }

  @DeleteMapping(LOCATION)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Remove the signed-in member's saved location",
      description = "Used when the member withdraws consent. Repeating it succeeds. 404 MEMBER_NOT_FOUND.")
  public void deleteMyLocation(JwtAuthenticationToken a) {
    locations.delete(id(a), sid(a));
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
