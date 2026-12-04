package com.jovx.api.partners.controller;

import com.jovx.api.partners.dto.StoreCategoryDtos.*;
import com.jovx.api.partners.service.StoreCategoryService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import jakarta.validation.Valid;
import java.io.IOException;
import java.util.List;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

/**
 * Administration of store categories (owner decisions 2026-12-04): SUPER_ADMIN, or ADMIN holding partner.create (the
 * permission that already creates categories; no new permission).
 */
@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('partner.create')")
public class StoreCategoryAdminController {
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private static final String BASE = "/api/v1/admin/store-categories";
  private static final String NAME_RULES = " name: one line, 1-60 characters once trimmed, inner spaces made one (400"
      + " INVALID_CATEGORY_NAME); unique ignoring case, spaces and Arabic normalization (diacritics, tatweel, hamza"
      + " forms, alef maqsura, taa marbuta) (409 CATEGORY_NAME_TAKEN).";
  private final StoreCategoryService categories;

  public StoreCategoryAdminController(StoreCategoryService categories) {
    this.categories = categories;
  }

  @GetMapping(BASE)
  @Operation(operationId = "adminStoreCategories", summary = "Every store category with its store counts",
      description = "Hidden ones included, in display order (sortOrder, then id). storeCount counts every store of"
          + " the category whatever its status; listedStoreCount the stores the public stores list shows.")
  public List<StoreCategoryView> adminStoreCategories(JwtAuthenticationToken actor) {
    return categories.list(id(actor), sid(actor));
  }

  @PostMapping(BASE)
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(operationId = "createStoreCategory", summary = "Create a store category",
      description = "Visible, without icon, after the last category. Retrying with the same requestId returns the"
          + " category already created, whatever the body." + NAME_RULES)
  public StoreCategoryView createStoreCategory(
      JwtAuthenticationToken actor, @Valid @RequestBody CreateStoreCategoryRequest body) {
    return categories.create(id(actor), sid(actor), body);
  }

  @PutMapping(BASE + "/order")
  @Operation(operationId = "reorderStoreCategories", summary = "Put every store category in a new order at once",
      description = "ids: every category id exactly once, hidden ones included, in the new order; sortOrder becomes"
          + " 10, 20, 30... in that order, in one transaction. Answers every category in its new order. Repeating it"
          + " changes nothing. 400 INVALID_ORDER when an id is missing, repeated or unknown.")
  public List<StoreCategoryView> reorderStoreCategories(
      JwtAuthenticationToken actor, @Valid @RequestBody ReorderStoreCategoriesRequest body) {
    return categories.reorder(id(actor), sid(actor), body.ids());
  }

  @PutMapping(BASE + "/{categoryId}")
  @Operation(operationId = "renameStoreCategory", summary = "Rename a store category",
      description = "Sending the current name changes nothing. 404 CATEGORY_NOT_FOUND." + NAME_RULES)
  public StoreCategoryView renameStoreCategory(
      JwtAuthenticationToken actor, @PathVariable UUID categoryId, @Valid @RequestBody RenameStoreCategoryRequest body) {
    return categories.rename(id(actor), sid(actor), categoryId, body.name());
  }

  @PutMapping(BASE + "/{categoryId}/visibility")
  @Operation(operationId = "setStoreCategoryVisibility", summary = "Hide or show a store category",
      description = "A hidden category is left out of GET /api/v1/public/store-categories only: its stores stay in"
          + " GET /api/v1/public/stores and in search, and the categoryId filter still finds them. Asking for the"
          + " current state changes nothing. 404 CATEGORY_NOT_FOUND.")
  public StoreCategoryView setStoreCategoryVisibility(
      JwtAuthenticationToken actor, @PathVariable UUID categoryId,
      @Valid @RequestBody StoreCategoryVisibilityRequest body) {
    return categories.setHidden(id(actor), sid(actor), categoryId, body.hidden());
  }

  @PutMapping(path = BASE + "/{categoryId}/icon", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @Operation(operationId = "uploadStoreCategoryIcon", summary = "Upload or replace a store category's icon",
      description = "Multipart part 'file': JPEG or PNG up to 2 MB; stored re-encoded as JPEG (at most 1200 px on the"
          + " long side) without metadata; the previous icon is removed. 400 IMAGE_TOO_LARGE, IMAGE_TYPE_NOT_ALLOWED"
          + " or IMAGE_UNREADABLE; 404 CATEGORY_NOT_FOUND; 409 IMAGE_UPLOAD_IN_PROGRESS while another upload of this"
          + " administrator runs; 413 IMAGE_TOO_LARGE above the request limit; 502 IMAGE_STORAGE_FAILED; 503"
          + " IMAGE_STORAGE_NOT_CONFIGURED or IMAGE_PROCESSING_BUSY. A refused call keeps the previous icon.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "413", description = "IMAGE_TOO_LARGE: over the request limit",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "502", description = "IMAGE_STORAGE_FAILED",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "503", description = "IMAGE_STORAGE_NOT_CONFIGURED or IMAGE_PROCESSING_BUSY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public StoreCategoryView uploadStoreCategoryIcon(
      JwtAuthenticationToken actor, @PathVariable UUID categoryId, @RequestPart("file") MultipartFile file) {
    byte[] bytes;
    try {
      bytes = file.getBytes();
    } catch (IOException e) {
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "IMAGE_UNREADABLE");
    }
    return categories.uploadIcon(id(actor), sid(actor), categoryId, bytes);
  }

  @DeleteMapping(BASE + "/{categoryId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(operationId = "deleteStoreCategory", summary = "Delete an empty store category",
      description = "Only a category without any store, whatever the store's status, can be deleted (409"
          + " CATEGORY_HAS_STORES: hide it instead). Its icon is removed. 404 CATEGORY_NOT_FOUND.")
  @ApiResponse(responseCode = "204", description = "Deleted")
  @ApiResponse(responseCode = "404", description = "CATEGORY_NOT_FOUND",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "409", description = "CATEGORY_HAS_STORES",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public void deleteStoreCategory(JwtAuthenticationToken actor, @PathVariable UUID categoryId) {
    categories.delete(id(actor), sid(actor), categoryId);
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
