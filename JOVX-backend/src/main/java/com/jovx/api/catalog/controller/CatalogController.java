package com.jovx.api.catalog.controller;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import com.jovx.api.catalog.dto.CatalogDtos.*;
import com.jovx.api.catalog.service.CatalogService;
import com.jovx.api.catalog.service.MemberProductService;
import jakarta.validation.Valid;
import java.io.IOException;
import java.util.*;
import org.springframework.context.annotation.Profile;
import org.springframework.http.*;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

@RestController
@Profile("local-postgres")
public class CatalogController {
  /** The shared error schema, registered by the OpenAPI configuration. */
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private static final String READ = "hasRole('PARTNER') or hasAuthority('catalog.read')";
  private static final String WRITE = "hasRole('PARTNER') or hasAuthority('catalog.submit')";
  /** Each MEMBER and each FAMILY_MEMBER account has its own favourites. */
  private static final String SHOPPER = "hasRole('MEMBER') or hasRole('FAMILY_MEMBER')";
  private static final String FAVOURITE = "/api/v1/member/products/{productId}/favourite";
  private static final String SORT = "Default NEWEST. Prices compare the member price;"
      + " SAVING_DESC is the saved amount, DISCOUNT_PERCENT_DESC the saved share of the price."
      + " RECOMMENDED is the Store's opening order: products of today's Home featured gold partners first,"
      + " then the other gold, silver, bronze and regular partners; one product per partner in turn, at most"
      + " four per partner before every partner had its share, categories alternating."
      + " The order is the same for everyone during a Damascus day, so offset and limit page through it."
      + " RANDOM is the order of the Store's all tab and needs seed: the first places are four random products of"
      + " the gold partners, then four of the silver partners, then of the bronze partners, then of the regular"
      + " partners (a partner with no tier in force), the draw being over products, not partners; a tier with fewer"
      + " than four gives what it has and the next follows at once. After them comes every other product in a"
      + " random order, and no product appears twice. Both the draw and the rest are decided by the seed alone: the"
      + " same seed gives the same list, so offset and limit page through it, and a new seed gives a new front and a"
      + " new order after it. Every other filter narrows the products first, and the rules run on what is left."
      + " With a text q, products whose name starts with it come first, then those whose name contains it elsewhere,"
      + " then those matching only the description, then those matching only through their store's name; inside each group the order of the chosen sort is kept."
      + " A product that is out of stock is not returned (and not counted) by any order.";
  private static final String BY_PARTNER = "A category's products in sections, one per partner, for a Store category tab."
      + " categoryId is required; cityId narrows the stores as in the product list. Sections come gold partners"
      + " first, then silver, bronze and regular partners, each group in the partners' order of today (regular"
      + " partners take daily turns too). A section holds at most 6 of the partner's products of the category:"
      + " they take daily turns (today the first 6, tomorrow the next 6), and productCount says how many products"
      + " the partner has in this category in all, so the app can offer view all (the partner's own store page,"
      + " opened with storeIds) when it is more than the products sent. A product that is out of stock is not"
      + " returned and not counted, so a partner whose products of the category are all out of stock has no"
      + " section, like a partner with no visible product in the category. offset and limit count sections"
      + " (default 10, at most 20); total counts every section and nextOffset is the offset of the next page, null"
      + " on the last one. The order is the same for everyone during a Damascus day, so pages follow one another."
      + " Every item has the shape of the product list. A category nobody has a visible product in (unknown or"
      + " hidden) gives no sections, as the product list gives no products for it. 400 INVALID_QUERY for a limit"
      + " outside 1..20 or an offset outside 0..10000, and 400 for a missing or malformed categoryId or cityId.";
  /** Still accepted because the released app sends it; nothing reads it. */
  private static final String IN_STOCK = "Accepted and ignored: a product that is out of stock is never returned,"
      + " with or without it.";
  /** The seed parameter, worded like the one of the stores list. */
  private static final String SEED = "Seed of sort=RANDOM: an integer from 0 to 2147483647 (31 bits). The same seed on"
      + " the same day gives the same order, so keep one seed for all the pages of one visit and take a new one to"
      + " reshuffle. Required with RANDOM; ignored with any other sort, but still checked for range.";
  private final CatalogService catalog;
  private final MemberProductService memberProducts;

  public CatalogController(CatalogService catalog, MemberProductService memberProducts) {
    this.catalog = catalog;
    this.memberProducts = memberProducts;
  }

  // ---- owning partner and assigned employees ----

  @GetMapping("/api/v1/partner/catalog/categories")
  @PreAuthorize(READ)
  public List<CategoryView> partnerCategories() {
    return catalog.activeCategories();
  }

  @GetMapping("/api/v1/partner/stores/{storeId}/products")
  @PreAuthorize(READ)
  public List<ProductView> products(JwtAuthenticationToken a, @PathVariable UUID storeId) {
    return catalog.storeProducts(id(a), sid(a), role(a), storeId);
  }

  @PostMapping("/api/v1/partner/stores/{storeId}/products")
  @ResponseStatus(HttpStatus.CREATED)
  @PreAuthorize(WRITE)
  public ProductView create(JwtAuthenticationToken a, @PathVariable UUID storeId, @Valid @RequestBody CreateProductRequest body) {
    return catalog.create(id(a), sid(a), role(a), storeId, body);
  }

  @PostMapping("/api/v1/partner/products/quote")
  @PreAuthorize(WRITE)
  @Operation(summary = "Preview the member price and points of a product",
      description = "Nothing is stored and no review starts. Runs the checks of create and update on the price, the"
          + " member price (automatic = price less the partner's minimum discount; a custom one may not be above it)"
          + " and the points (null = the minimum for the price) and returns what the customer would see: memberPriceAmount,"
          + " discountPercent (whole, rounded down) and the minimum and effective points. 400 INVALID_PRICE,"
          + " MEMBER_PRICE_BELOW_MINIMUM_DISCOUNT or POINTS_BELOW_MINIMUM as when saving the product.")
  public QuoteView quote(JwtAuthenticationToken a, @Valid @RequestBody QuoteRequest body) {
    return catalog.quote(id(a), sid(a), role(a), body);
  }

  @PutMapping("/api/v1/partner/products/{productId}")
  @PreAuthorize(WRITE)
  public ProductView update(JwtAuthenticationToken a, @PathVariable UUID productId, @Valid @RequestBody UpdateProductRequest body) {
    return catalog.update(id(a), sid(a), role(a), productId, body);
  }

  @PutMapping("/api/v1/partner/products/{productId}/stock")
  @PreAuthorize(WRITE)
  public ProductView stock(JwtAuthenticationToken a, @PathVariable UUID productId, @Valid @RequestBody StockRequest body) {
    return catalog.setStock(id(a), sid(a), role(a), productId, body.stock());
  }

  @PutMapping("/api/v1/partner/products/{productId}/published")
  @PreAuthorize(WRITE)
  public ProductView published(JwtAuthenticationToken a, @PathVariable UUID productId, @Valid @RequestBody PublishedRequest body) {
    return catalog.setPublished(id(a), sid(a), role(a), productId, body.published());
  }

  @DeleteMapping("/api/v1/partner/products/{productId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(WRITE)
  public void delete(JwtAuthenticationToken a, @PathVariable UUID productId) {
    catalog.delete(id(a), sid(a), role(a), productId);
  }

  @PostMapping(path = "/api/v1/partner/products/{productId}/images", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @PreAuthorize(WRITE)
  @Operation(summary = "Add a product image",
      description = "Multipart part 'file': JPEG or PNG up to 2 MB; stored re-encoded as JPEG without metadata."
          + " 400 IMAGE_TOO_LARGE, IMAGE_TYPE_NOT_ALLOWED or IMAGE_UNREADABLE; 409 TOO_MANY_IMAGES;"
          + " 409 IMAGE_UPLOAD_IN_PROGRESS while another upload of this account runs;"
          + " 413 IMAGE_TOO_LARGE above the request limit; 503 IMAGE_STORAGE_NOT_CONFIGURED, or"
          + " IMAGE_PROCESSING_BUSY (retry shortly).")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "413", description = "IMAGE_TOO_LARGE: over the request limit",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  @ApiResponse(responseCode = "503", description = "IMAGE_STORAGE_NOT_CONFIGURED or IMAGE_PROCESSING_BUSY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public ProductView addImage(JwtAuthenticationToken a, @PathVariable UUID productId, @RequestPart("file") MultipartFile file) {
    byte[] bytes;
    try { bytes = file.getBytes(); }
    catch (IOException e) { throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "IMAGE_UNREADABLE"); }
    return catalog.addImage(id(a), sid(a), role(a), productId, bytes);
  }

  @DeleteMapping("/api/v1/partner/products/{productId}/images/{imageId}")
  @PreAuthorize(WRITE)
  public ProductView removeImage(JwtAuthenticationToken a, @PathVariable UUID productId, @PathVariable UUID imageId) {
    return catalog.removeImage(id(a), sid(a), role(a), productId, imageId);
  }

  // ---- public: members and guests ----

  @GetMapping("/api/v1/public/product-categories")
  public List<CategoryView> publicCategories() {
    return catalog.activeCategories();
  }

  @GetMapping("/api/v1/public/stores/{storeId}/products")
  public List<PublicProductView> publicProducts(@PathVariable UUID storeId) {
    return catalog.publicStoreProducts(storeId);
  }

  @GetMapping("/api/v1/public/products")
  @Operation(summary = "Search the Store's products",
      description = "Visible products of the listed stores, filtered, ordered and paged by offset and limit (default"
          + " 20, at most 50). 400 INVALID_QUERY for a bad filter, sort, limit or offset, for sort=RANDOM without"
          + " seed, and for a seed that is not an integer from 0 to 2147483647 (also with another sort, where it is"
          + " otherwise ignored), as in the stores list. A product whose tracked stock is zero is never listed (owner"
          + " decision 2026-12-21; products without a stock count are unlimited), so the inStock filter is accepted"
          + " but changes nothing.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "400", description = "INVALID_QUERY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public PublicProductPage publicSearch(
      @RequestParam(required = false) String q,
      @RequestParam(required = false) UUID categoryId,
      @RequestParam(required = false) UUID cityId,
      @RequestParam(required = false) UUID storeId,
      @RequestParam(required = false) Long minPrice,
      @RequestParam(required = false) Long maxPrice,
      @io.swagger.v3.oas.annotations.Parameter(description = IN_STOCK)
      @RequestParam(required = false) Boolean inStock,
      @io.swagger.v3.oas.annotations.Parameter(description = SORT, schema = @Schema(allowableValues = {"NEWEST",
          "PRICE_ASC", "PRICE_DESC", "SAVING_DESC", "POINTS_DESC", "NAME", "DISCOUNT_PERCENT_DESC", "RECOMMENDED", "RANDOM"}))
      @RequestParam(required = false) String sort,
      @io.swagger.v3.oas.annotations.Parameter(description = SEED, schema = @Schema(type = "integer", format = "int32",
          minimum = "0", maximum = "2147483647"))
      @RequestParam(required = false) String seed,
      @RequestParam(required = false) Integer offset,
      @RequestParam(required = false) Integer limit) {
    return catalog.publicSearch(q, categoryId, cityId, storeId, minPrice, maxPrice, sort, seed, offset, limit);
  }

  @GetMapping("/api/v1/public/products/by-partner")
  @Operation(summary = "A category's products in sections, one per partner", description = BY_PARTNER)
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "400", description = "INVALID_QUERY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public PartnerSectionPage publicProductsByPartner(
      @RequestParam UUID categoryId,
      @RequestParam(required = false) UUID cityId,
      @io.swagger.v3.oas.annotations.Parameter(description = "Sections to skip.") @RequestParam(required = false) Integer offset,
      @io.swagger.v3.oas.annotations.Parameter(description = "Sections per page: 1 to 20, default 10.")
      @RequestParam(required = false) Integer limit) {
    return catalog.publicProductsByPartner(categoryId, cityId, offset, limit);
  }

  // ---- signed-in members and family accounts ----

  @GetMapping("/api/v1/member/products")
  @PreAuthorize(SHOPPER)
  @Operation(summary = "The Store's products for the signed-in account, with its favourites",
      description = "GET /public/products for a MEMBER or FAMILY_MEMBER account: the same filters, orders, paging"
          + " and items, and every item carries favourite (whether this account marked the product)."
          + " favouritesOnly=true narrows the list to the account's favourites; every other filter and every sort,"
          + " RECOMMENDED and RANDOM included, still applies, and total counts the narrowed list. A favourite that is hidden,"
          + " deleted or out of an active store is not listed. 400 INVALID_QUERY as on the public route.")
  public PublicProductPage memberProducts(
      JwtAuthenticationToken a,
      @RequestParam(required = false) String q,
      @RequestParam(required = false) UUID categoryId,
      @RequestParam(required = false) UUID cityId,
      @RequestParam(required = false) UUID storeId,
      @RequestParam(required = false) Long minPrice,
      @RequestParam(required = false) Long maxPrice,
      @io.swagger.v3.oas.annotations.Parameter(description = IN_STOCK)
      @RequestParam(required = false) Boolean inStock,
      @io.swagger.v3.oas.annotations.Parameter(description = "true: only the products this account marked.")
      @RequestParam(required = false) Boolean favouritesOnly,
      @io.swagger.v3.oas.annotations.Parameter(description = SORT, schema = @Schema(allowableValues = {"NEWEST",
          "PRICE_ASC", "PRICE_DESC", "SAVING_DESC", "POINTS_DESC", "NAME", "DISCOUNT_PERCENT_DESC", "RECOMMENDED", "RANDOM"}))
      @RequestParam(required = false) String sort,
      @io.swagger.v3.oas.annotations.Parameter(description = SEED, schema = @Schema(type = "integer", format = "int32",
          minimum = "0", maximum = "2147483647"))
      @RequestParam(required = false) String seed,
      @RequestParam(required = false) Integer offset,
      @RequestParam(required = false) Integer limit) {
    return memberProducts.search(id(a), sid(a), role(a), favouritesOnly, q, categoryId, cityId, storeId, minPrice,
        maxPrice, sort, seed, offset, limit);
  }

  @GetMapping("/api/v1/member/products/by-partner")
  @PreAuthorize(SHOPPER)
  @Operation(summary = "A category's products in sections for the signed-in account, with its favourites",
      description = "GET /public/products/by-partner for a MEMBER or FAMILY_MEMBER account: the same sections, paging"
          + " and items, and every product carries favourite (whether this account marked it). " + BY_PARTNER)
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "400", description = "INVALID_QUERY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public PartnerSectionPage memberProductsByPartner(
      JwtAuthenticationToken a,
      @RequestParam UUID categoryId,
      @RequestParam(required = false) UUID cityId,
      @io.swagger.v3.oas.annotations.Parameter(description = "Sections to skip.") @RequestParam(required = false) Integer offset,
      @io.swagger.v3.oas.annotations.Parameter(description = "Sections per page: 1 to 20, default 10.")
      @RequestParam(required = false) Integer limit) {
    return memberProducts.productsByPartner(id(a), sid(a), role(a), categoryId, cityId, offset, limit);
  }

  @PutMapping(FAVOURITE)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(SHOPPER)
  @Operation(summary = "Mark a product as a favourite of the signed-in account",
      description = "Each MEMBER and each FAMILY_MEMBER account has its own favourites. Marking a favourite again"
          + " changes nothing, so a retry is safe. 404 PRODUCT_NOT_FOUND for an unknown product and for one"
          + " members cannot see now (waiting for review, hidden, deleted, or its store or partner not active).")
  @ApiResponse(responseCode = "204", description = "The product is a favourite")
  @ApiResponse(responseCode = "404", description = "PRODUCT_NOT_FOUND",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public void addProductFavourite(JwtAuthenticationToken a, @PathVariable UUID productId) {
    memberProducts.add(id(a), sid(a), role(a), productId);
  }

  @DeleteMapping(FAVOURITE)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(SHOPPER)
  @Operation(summary = "Remove a product from the favourites of the signed-in account",
      description = "Always 204 for a signed-in account: afterwards the product is not a favourite, whether it was"
          + " one or not, also for a product that is hidden or deleted by now and for an unknown id. A retry is safe.")
  @ApiResponse(responseCode = "204", description = "The product is not a favourite")
  public void removeProductFavourite(JwtAuthenticationToken a, @PathVariable UUID productId) {
    memberProducts.remove(id(a), sid(a), role(a), productId);
  }

  /** Development storage only; online images are served by Cloudflare R2. */
  @GetMapping("/api/v1/public/images/products/{productId}/{file}")
  public ResponseEntity<byte[]> image(@PathVariable String productId, @PathVariable String file) {
    return catalog.localImage("products/" + productId + "/" + file)
        .map(bytes -> ResponseEntity.ok().contentType(MediaType.IMAGE_JPEG)
            .cacheControl(CacheControl.maxAge(java.time.Duration.ofDays(365)).cachePublic()).body(bytes))
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }

  static String role(JwtAuthenticationToken a) {
    return a.getToken().getClaimAsString("role");
  }
}
