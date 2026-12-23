package com.jovx.api.partners.controller;

import com.jovx.api.partners.dto.PartnerDtos.FeaturedPartnerList;
import com.jovx.api.partners.dto.PartnerDtos.PublicStoreItem;
import com.jovx.api.partners.dto.PartnerDtos.PublicStorePage;
import com.jovx.api.partners.dto.StoreCategoryDtos.PublicStoreCategoryList;
import com.jovx.api.partners.model.PartnerModels.PublicStore;
import com.jovx.api.partners.service.PartnerDirectoryService;
import com.jovx.api.partners.service.StoreCategoryService;
import com.jovx.api.partners.service.StoreLogoService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import java.util.List;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/** Public guest browsing (plan decision 44): no accounts, phones of logins or internal ids of owners. */
@RestController
@Profile("local-postgres")
public class PublicPartnerController {
  /** The seed parameter of the stores routes, shared with the member route. */
  static final String SEED = "Seed of sort=RANDOM: an integer from 0 to 2147483647 (31 bits). The same seed gives the"
      + " same order, so keep one seed for all the pages of one visit and take a new one to reshuffle. Required with"
      + " RANDOM; ignored with any other sort, but still checked for range.";

  private final PartnerDirectoryService directory;
  private final StoreCategoryService categories;
  private final StoreLogoService logos;

  public PublicPartnerController(PartnerDirectoryService directory, StoreCategoryService categories,
      StoreLogoService logos) {
    this.directory = directory;
    this.categories = categories;
    this.logos = logos;
  }

  /**
   * Optional cityId: only stores located in that city (default-city filter).
   *
   * @deprecated flat, unpaged and without tiers; use {@code GET /api/v1/public/stores}
   */
  @Deprecated
  @GetMapping("/api/v1/public/partners")
  @Operation(summary = "Deprecated: flat list of stores", deprecated = true,
      description = "Kept for the released apps. Use GET /api/v1/public/stores (paged, searchable, tier order).")
  public List<PublicStore> partners(
      @RequestParam(required = false) java.util.UUID cityId) {
    return directory.publicDirectory(cityId);
  }

  @GetMapping("/api/v1/public/stores")
  @Operation(operationId = "publicStores", summary = "Stores directory with tiers",
      description = "Public. Active stores of active partners. Without an explicit sort (also with q, cityId or"
          + " categoryId) the order is gold, silver, bronze, then regular; inside each tier partners take daily"
          + " turns (the same order for everyone during one Damascus day, shown in 'day') and a partner's stores"
          + " stay together; regular partners are by name. An explicit sort (NEAREST, DISCOUNT_DESC, NAME) is kept"
          + " exactly, with no tier priority. q matches the store name, the category name or a product name"
          + " (Arabic normalization). tier: FEATURED (gold, silver, bronze), GOLD, SILVER, BRONZE or REGULAR."
          + " lat and lng come together; NEAREST needs both and distanceMeters is set whenever they are given."
          + " 400 INVALID_QUERY for a bad sort, tier, limit, offset, text longer than 100, one of lat/lng alone,"
          + " or NEAREST without both. openNow=true keeps only the stores open at this moment in Asia/Damascus time,"
          + " from their weekly hours: the opening time is included and the closing time is not; a closing time"
          + " before the opening time passes midnight (open from opensAt until closesAt the next day, so just after"
          + " midnight the previous day's late hours count); a closed day has no hours; a store with no hours entered"
          + " is left out. opensAt equal to closesAt cannot be saved (INVALID_STORE_HOURS), so it never occurs."
          + " openNow combines with every other filter and sort, and total counts after it; absent or false filters"
          + " nothing; any other value is 400 INVALID_QUERY. Stores of a hidden category are listed like any other."
          + " Each store carries its partner's id and rating (ratingAverage null and"
          + " ratingCount 0 while the partner has no visible rating)."
          + " sort=RANDOM (with seed) lists the partners in a pseudo-random order decided only by the seed and the"
          + " partner id: no tier priority and no daily turn, a partner's stores stay together in name order, and the"
          + " same seed over the same stores gives the same order on every call, so offset and limit page through one"
          + " stable list; a new seed gives a new order. Every filter narrows the list first, as with the other sorts."
          + " RANDOM without seed, or a seed that is not an integer from 0 to 2147483647 (also with another sort,"
          + " where it is otherwise ignored), is 400 INVALID_QUERY. The default order is unchanged.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "400", description = "INVALID_QUERY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = "#/components/schemas/ApiError")))
  public PublicStorePage stores(
      @Parameter(description = "Search text, at most 100 characters.") @RequestParam(required = false) String q,
      @RequestParam(required = false) UUID cityId,
      @RequestParam(required = false) UUID categoryId,
      @Parameter(description = "FEATURED, GOLD, SILVER, BRONZE or REGULAR") @RequestParam(required = false) String tier,
      @Parameter(description = "DEFAULT, NEAREST, DISCOUNT_DESC, NAME or RANDOM (RANDOM needs seed)") @RequestParam(required = false) String sort,
      @RequestParam(required = false) Double lat,
      @RequestParam(required = false) Double lng,
      @Parameter(description = "0 to 10000 (default 0)") @RequestParam(required = false) Integer offset,
      @Parameter(description = "1 to 50 (default 20)") @RequestParam(required = false) Integer limit,
      @Parameter(description = "true: only stores open now (Asia/Damascus); false or absent: no filter",
          schema = @Schema(type = "boolean")) @RequestParam(required = false) String openNow,
      @Parameter(description = SEED, schema = @Schema(type = "integer", format = "int32", minimum = "0",
          maximum = "2147483647")) @RequestParam(required = false) String seed) {
    return directory.stores(q, cityId, categoryId, tier, sort, lat, lng, offset, limit, openNow, seed);
  }

  @GetMapping("/api/v1/public/stores/{storeId}")
  @Operation(operationId = "publicStore", summary = "One store of the directory",
      description = "Public. The same item GET /api/v1/public/stores lists for this store, for a store that list would"
          + " show (an active store of an active partner), with the tier in force today, the partner's id and rating,"
          + " the weekly hours and whatsappPhone (the partner's own contact phone in E.164, null when it has none). lat and lng come together and fill distanceMeters; without them it is"
          + " null. 404 STORE_NOT_FOUND for an unknown id and for a store the list never shows (suspended, pending, or"
          + " of a partner that is not active). 400 INVALID_QUERY for one of lat/lng alone, a value out of range, or an"
          + " id that is not a UUID. Not cached, like the list.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "400", description = "INVALID_QUERY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = "#/components/schemas/ApiError")))
  @ApiResponse(responseCode = "404", description = "STORE_NOT_FOUND",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = "#/components/schemas/ApiError")))
  public PublicStoreItem store(
      @Parameter(description = "The store's id, as in the stores list") @PathVariable UUID storeId,
      @Parameter(description = "Latitude, -90 to 90; only together with lng") @RequestParam(required = false) Double lat,
      @Parameter(description = "Longitude, -180 to 180; only together with lat") @RequestParam(required = false) Double lng) {
    return directory.store(storeId, lat, lng);
  }

  @GetMapping("/api/v1/public/store-categories")
  @Operation(operationId = "publicStoreCategories", summary = "Store categories of the member app",
      description = "Public. Visible categories in the order administration set, each with how many stores"
          + " GET /api/v1/public/stores lists in it (active store of an active partner). Hidden categories and"
          + " categories without such a store are left out. iconUrl is null for a category without an icon.")
  public PublicStoreCategoryList publicStoreCategories() {
    return categories.publicList();
  }

  /** Development storage only; online icons are served by the storage provider. */
  @GetMapping("/api/v1/public/images/store-categories/{categoryId}/{file}")
  public ResponseEntity<byte[]> storeCategoryIcon(@PathVariable String categoryId, @PathVariable String file) {
    return categories.localImage("store-categories/" + categoryId + "/" + file)
        .map(bytes -> ResponseEntity.ok().contentType(MediaType.IMAGE_JPEG)
            .cacheControl(CacheControl.maxAge(java.time.Duration.ofDays(365)).cachePublic()).body(bytes))
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  /** Development storage only; online logos are served by the storage provider. */
  @GetMapping("/api/v1/public/images/store-logos/{storeId}/{file}")
  public ResponseEntity<byte[]> storeLogo(@PathVariable String storeId, @PathVariable String file) {
    return logos.localImage("store-logos/" + storeId + "/" + file)
        .map(bytes -> ResponseEntity.ok().contentType(MediaType.IMAGE_JPEG)
            .cacheControl(CacheControl.maxAge(java.time.Duration.ofDays(365)).cachePublic()).body(bytes))
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  @GetMapping("/api/v1/public/home/featured-partners")
  @Operation(operationId = "publicFeaturedPartners", summary = "Home: featured partners",
      description = "Public. Up to 3 gold partners only (never silver or bronze), with the same daily turns as the"
          + " gold partners of the stores list, already in display order: on the same day and cityId they are the first"
          + " gold partners of GET /public/stores in its default order. One card per partner with its first store and"
          + " how many stores it has in the chosen city (or in all). Fewer gold partners give fewer cards; none gives an"
          + " empty list. Each card carries its partner's id and rating like the stores list. limit is accepted from 1"
          + " to 6 for older apps, but at most 3 cards come back. lat and lng are optional and come together, as in"
          + " GET /public/stores: with them every card carries distanceMeters, the whole metres from that position to"
          + " the nearest of the stores the card stands for (the partner's stores counted in storeCount) that have a"
          + " map point; it is null when lat and lng are absent or none of those stores has a map point. The position"
          + " only fills distanceMeters: it never changes which partners come back or their order, and nothing about it"
          + " is stored. 400 INVALID_QUERY when limit is outside 1-6, or for one of lat/lng alone or out of range"
          + " (latitude within 90, longitude within 180).")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "400", description = "INVALID_QUERY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = "#/components/schemas/ApiError")))
  public FeaturedPartnerList featuredPartners(
      @RequestParam(required = false) UUID cityId,
      @Parameter(description = "1 to 6 (default 3); at most 3 cards come back") @RequestParam(required = false) Integer limit,
      @RequestParam(required = false) Double lat,
      @RequestParam(required = false) Double lng) {
    return directory.featuredPartners(cityId, limit, lat, lng);
  }
}
