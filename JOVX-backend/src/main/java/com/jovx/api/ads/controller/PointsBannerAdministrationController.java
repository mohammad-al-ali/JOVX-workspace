package com.jovx.api.ads.controller;

import com.jovx.api.ads.dto.PointsBannerDtos.*;
import com.jovx.api.ads.service.PointsBannerService;
import io.swagger.v3.oas.annotations.Operation;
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

/** Administration of the points banner: SUPER_ADMIN, or ADMIN with ads.manage (owner decisions 2026-12-20). */
@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('ads.manage')")
public class PointsBannerAdministrationController {
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private final PointsBannerService banner;

  public PointsBannerAdministrationController(PointsBannerService banner) {
    this.banner = banner;
  }

  @GetMapping("/api/v1/admin/points-banner")
  @Operation(operationId = "adminPointsBanner", summary = "Read the points banner",
      description = "The one banner of the member app's points page and points store page. title and text are empty"
          + " until the first save; visible says whether its audience sees it now (switched on and written). audience: ALL"
          + " (card holders and family members), HOLDER (only card holders) or FAMILY (only family members).")
  public AdminPointsBanner adminPointsBanner(JwtAuthenticationToken actor) {
    return banner.read(id(actor), sid(actor));
  }

  @PutMapping("/api/v1/admin/points-banner")
  @Operation(operationId = "savePointsBanner", summary = "Write the points banner's title, text, switch and audience",
      description = "Replaces title (up to 60 characters once trimmed), text (up to 140) and enabled; both are one"
          + " line, and the image has its own calls. audience is ALL, HOLDER or FAMILY; left out, it stays as it is."
          + " Saving the same values again changes nothing visible. 400 INVALID_POINTS_BANNER_TITLE,"
          + " INVALID_POINTS_BANNER_TEXT, INVALID_POINTS_BANNER_AUDIENCE, or INVALID_POINTS_BANNER for an enabled"
          + " banner with an empty title or text.")
  public AdminPointsBanner savePointsBanner(
      JwtAuthenticationToken actor, @Valid @RequestBody SavePointsBannerRequest body) {
    return banner.save(id(actor), sid(actor), body);
  }

  @PutMapping(path = "/api/v1/admin/points-banner/image", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @Operation(operationId = "uploadPointsBannerImage", summary = "Upload or replace the points banner's image",
      description = "Multipart part 'file': JPEG or PNG up to 2 MB; stored re-encoded as JPEG (at most 1200 px on"
          + " the long side) without metadata. 400 IMAGE_TOO_LARGE, IMAGE_TYPE_NOT_ALLOWED or IMAGE_UNREADABLE; 409"
          + " IMAGE_UPLOAD_IN_PROGRESS while another upload of this administrator runs; 413 IMAGE_TOO_LARGE above the"
          + " request limit; 502 IMAGE_STORAGE_FAILED; 503 IMAGE_STORAGE_NOT_CONFIGURED or IMAGE_PROCESSING_BUSY. A"
          + " refused call keeps the previous image.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "413", description = "IMAGE_TOO_LARGE: over the request limit",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "502", description = "IMAGE_STORAGE_FAILED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "503", description = "IMAGE_STORAGE_NOT_CONFIGURED or IMAGE_PROCESSING_BUSY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public AdminPointsBanner uploadPointsBannerImage(
      JwtAuthenticationToken actor, @RequestPart("file") MultipartFile file) {
    byte[] bytes;
    try {
      bytes = file.getBytes();
    } catch (IOException e) {
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "IMAGE_UNREADABLE");
    }
    return banner.uploadImage(id(actor), sid(actor), bytes);
  }

  @DeleteMapping("/api/v1/admin/points-banner/image")
  @Operation(operationId = "removePointsBannerImage", summary = "Remove the points banner's image",
      description = "The banner keeps its title and text and is shown without a picture. Removing when there is no"
          + " image changes nothing.")
  public AdminPointsBanner removePointsBannerImage(JwtAuthenticationToken actor) {
    return banner.removeImage(id(actor), sid(actor));
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
