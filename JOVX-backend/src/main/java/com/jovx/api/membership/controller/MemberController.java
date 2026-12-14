package com.jovx.api.membership.controller;

import static com.jovx.api.membership.controller.MembershipAdminController.id;
import static com.jovx.api.membership.controller.MembershipAdminController.sid;

import com.jovx.api.membership.dto.MembershipDtos.*;
import com.jovx.api.membership.service.MemberAvatarService;
import com.jovx.api.membership.service.MemberSelfService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import jakarta.validation.Valid;
import java.io.IOException;
import java.util.List;
import org.springframework.context.annotation.Profile;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

@RestController
@Profile("local-postgres")
public class MemberController {
  /** The shared error schema, registered by the OpenAPI configuration. */
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private final MemberSelfService service;
  private final MemberAvatarService avatars;
  public MemberController(MemberSelfService service, MemberAvatarService avatars) {
    this.service = service;
    this.avatars = avatars;
  }

  /** Public and rate limited: sets the first PIN with the physical card (decision 44). */
  @PostMapping("/api/v1/member/claim")
  @Operation(summary = "Set the first PIN with the physical card",
      description = "The member keeps the recovery code printed with the card, and recoveryCode is null. Only a"
          + " membership sold before cards carried a code gets its first one here, shown once. A repeated call"
          + " is 409 ACCOUNT_ALREADY_CLAIMED."
          + " 400 CARD_CLAIM_REJECTED, PIN_TOO_WEAK (the chosen PIN is too easy to guess; answered before the card is looked up) or"
          + " INVALID_REQUEST; 409 CARD_SUSPENDED; 413 REQUEST_TOO_LARGE;"
          + " 429 RATE_LIMITED.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  public ClaimResult claim(@Valid @RequestBody ClaimRequest body) {
    return service.claim(body);
  }

  /** Public: guests see what they can subscribe to. */
  @GetMapping("/api/v1/public/membership-plans")
  public List<PlanView> publicPlans() {
    return service.publicPlans();
  }

  @GetMapping("/api/v1/member/me")
  @PreAuthorize("hasRole('MEMBER')")
  public MemberProfile me(JwtAuthenticationToken a) {
    return service.profile(id(a), sid(a));
  }

  /** Idempotent: sending the stored value again changes and records nothing. */
  @PutMapping("/api/v1/member/birth-date")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize("hasRole('MEMBER')")
  @Operation(summary = "Set or clear the signed-in member's birth date",
      description = "birthDate is yyyy-MM-dd, or null to clear. It must be before today (Damascus) and at most 120"
          + " years ago, otherwise 400 BIRTH_DATE_INVALID; a malformed date is 400 INVALID_REQUEST.")
  public void birthDate(JwtAuthenticationToken a, @Valid @RequestBody BirthDateRequest body) {
    service.changeBirthDate(id(a), sid(a), body);
  }

  @PutMapping(path = "/api/v1/member/avatar", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @PreAuthorize("hasRole('MEMBER')")
  @Operation(summary = "Upload or replace the signed-in member's picture",
      description = "Multipart part 'file': JPEG or PNG up to 2 MB; stored re-encoded as JPEG without metadata."
          + " 400 IMAGE_TOO_LARGE, IMAGE_TYPE_NOT_ALLOWED or IMAGE_UNREADABLE; 413 IMAGE_TOO_LARGE above the request"
          + " limit; 409 AVATAR_CHANGE_LIMIT after 10 uploads, or 10 unusable files, in 24 hours;"
          + " 409 AVATAR_UPLOAD_IN_PROGRESS while another upload of this member runs; 502 IMAGE_STORAGE_FAILED;"
          + " 503 IMAGE_STORAGE_NOT_CONFIGURED, or IMAGE_PROCESSING_BUSY (retry shortly)."
          + " A refused call keeps the previous picture.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "413", description = "IMAGE_TOO_LARGE: over the request limit",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "502", description = "IMAGE_STORAGE_FAILED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "503", description = "IMAGE_STORAGE_NOT_CONFIGURED or IMAGE_PROCESSING_BUSY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public AvatarView uploadAvatar(JwtAuthenticationToken a, @RequestPart("file") MultipartFile file) {
    byte[] bytes;
    try {
      bytes = file.getBytes();
    } catch (IOException e) {
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "IMAGE_UNREADABLE");
    }
    return avatars.upload(id(a), sid(a), bytes);
  }

  /** Idempotent: removing a picture that is not there succeeds and records nothing. */
  @DeleteMapping("/api/v1/member/avatar")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize("hasRole('MEMBER')")
  @Operation(summary = "Remove the signed-in member's picture")
  public void deleteAvatar(JwtAuthenticationToken a) {
    avatars.delete(id(a), sid(a));
  }

  /** Public, development storage only; online pictures are served by the storage provider. */
  @GetMapping("/api/v1/public/images/avatars/{memberId}/{file}")
  public ResponseEntity<byte[]> avatarImage(@PathVariable String memberId, @PathVariable String file) {
    return avatars.localImage("avatars/" + memberId + "/" + file)
        .map(bytes -> ResponseEntity.ok().contentType(MediaType.IMAGE_JPEG)
            .cacheControl(CacheControl.maxAge(java.time.Duration.ofDays(1)).cachePublic()).body(bytes))
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  @PostMapping("/api/v1/member/scan-token")
  @PreAuthorize("hasRole('MEMBER') or hasRole('FAMILY_MEMBER')")
  @Operation(summary = "A fresh 60-second QR code for the point of sale",
      description = "A family account gets a code for the card holder's membership: the sale is recorded for the"
          + " family account and the points go to the holder. 404 MEMBER_NOT_FOUND; 409 MEMBERSHIP_EXPIRED or"
          + " CARD_NOT_ACTIVE, both about the card holder.")
  public ScanToken scanToken(JwtAuthenticationToken a) {
    return service.scanToken(id(a), sid(a), a.getToken().getClaimAsString("role"));
  }
}
