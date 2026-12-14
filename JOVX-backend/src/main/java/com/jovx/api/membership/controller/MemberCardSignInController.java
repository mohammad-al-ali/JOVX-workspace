package com.jovx.api.membership.controller;

import com.jovx.api.membership.dto.MembershipDtos.*;
import com.jovx.api.membership.service.MemberCardSignInService;
import com.jovx.api.security.api.LoginResult;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import jakarta.validation.Valid;
import org.springframework.context.annotation.Profile;
import org.springframework.web.bind.annotation.*;

/** Public and rate limited like the claim; POST so the card code never appears in a URL or an access log. */
@RestController
@Profile("local-postgres")
public class MemberCardSignInController {
  /** The shared error schema, registered by the OpenAPI configuration. */
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private final MemberCardSignInService service;

  public MemberCardSignInController(MemberCardSignInService service) {
    this.service = service;
  }

  @PostMapping("/api/v1/member/card-state")
  @Operation(summary = "Which screen a scanned printed card opens",
      description = "Public, before any PIN. state is NEW (not activated: set the first PIN with the claim),"
          + " ACTIVATED (ask for the PIN), SUSPENDED (the card cannot sign in; phone sign-in still works) or UNKNOWN."
          + " UNKNOWN covers a malformed code, a code that does not exist, a card without a member and a deleted"
          + " account, and these cannot be told apart. Nothing about the holder is revealed."
          + " 400 INVALID_REQUEST; 413 REQUEST_TOO_LARGE; 429 RATE_LIMITED (per IP address, with Retry-After).")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "429", description = "RATE_LIMITED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public CardStateView cardState(@Valid @RequestBody CardStateRequest body) {
    return service.state(body);
  }

  @PostMapping("/api/v1/member/card-login")
  @Operation(summary = "Sign in with the scanned printed card and the PIN",
      description = "Public. The answer is exactly the one of POST /api/v1/auth/login. Only the member the card is"
          + " assigned to signs in this way; family accounts keep signing in by phone. A wrong PIN counts on the same"
          + " lockout as a wrong PIN by phone, and a locked account is locked for both."
          + " 400 INVALID_REQUEST; 401 INVALID_CREDENTIALS (wrong PIN, or a card that is malformed, unknown,"
          + " without a member, deleted or whose account was never activated; no difference between them);"
          + " 409 CARD_SUSPENDED (the PIN is not checked and no attempt is counted); 413 REQUEST_TOO_LARGE;"
          + " 423 ACCOUNT_LOCKED (Retry-After); 429 RATE_LIMITED (per IP address, with Retry-After).")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "401", description = "INVALID_CREDENTIALS",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "409", description = "CARD_SUSPENDED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "423", description = "ACCOUNT_LOCKED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "429", description = "RATE_LIMITED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public LoginResult cardLogin(@Valid @RequestBody CardLoginRequest body) {
    return service.login(body);
  }
}
