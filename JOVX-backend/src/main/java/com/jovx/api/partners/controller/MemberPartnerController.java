package com.jovx.api.partners.controller;

import com.jovx.api.partners.dto.PartnerDtos.PartnerFavouriteIds;
import com.jovx.api.partners.dto.PartnerDtos.PublicStorePage;
import com.jovx.api.partners.service.MemberPartnerService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/**
 * The partners as a signed-in MEMBER or FAMILY_MEMBER account sees them: its favourite partners and the stores list
 * that shows them. Each account has its own favourites (owner decisions 2026-12-14).
 */
@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('MEMBER') or hasRole('FAMILY_MEMBER')")
public class MemberPartnerController {
  private static final String FAVOURITE = "/api/v1/member/partners/{partnerId}/favourite";
  private static final String API_ERROR = "#/components/schemas/ApiError";
  private static final String SEED = PublicPartnerController.SEED;
  private final MemberPartnerService partners;

  public MemberPartnerController(MemberPartnerService partners) {
    this.partners = partners;
  }

  @GetMapping("/api/v1/member/stores")
  @Operation(operationId = "memberStores", summary = "The stores directory for the signed-in account, with its favourites",
      description = "GET /public/stores for a MEMBER or FAMILY_MEMBER account: the same filters, orders, paging and"
          + " items, and every item carries favourite (whether this account marked the store's partner; every store"
          + " of a favourite partner is a favourite). favouritesOnly=true keeps only the stores of the partners the"
          + " account marked; every other filter and every sort still applies, the narrowing happens before the order"
          + " and the paging (as tier and openNow do), and total counts the narrowed list. A favourite partner that"
          + " is suspended or terminated, or whose stores are all inactive, is not listed. 400 INVALID_QUERY as on"
          + " the public route.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  @ApiResponse(responseCode = "400", description = "INVALID_QUERY",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public PublicStorePage memberStores(
      JwtAuthenticationToken a,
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
      @Parameter(description = "true: only the stores of the partners this account marked.")
      @RequestParam(required = false) Boolean favouritesOnly,
      @Parameter(description = SEED, schema = @Schema(type = "integer", format = "int32", minimum = "0",
          maximum = "2147483647")) @RequestParam(required = false) String seed) {
    return partners.stores(id(a), sid(a), role(a), favouritesOnly, q, cityId, categoryId, tier, sort, lat, lng, offset,
        limit, openNow, seed);
  }

  @GetMapping("/api/v1/member/partner-favourites")
  @Operation(operationId = "partnerFavouriteIds", summary = "The partners the signed-in account marked as favourites",
      description = "The ids of every partner the signed-in MEMBER or FAMILY_MEMBER account marked, whatever the partner's"
          + " status now (the set GET /member/stores uses for favourite), ordered by the id as text so the answer is"
          + " stable. For the places that show a partner without GET /member/stores, such as the featured partners."
          + " Each account has its own list; no paging and no filters; an account with none gets an empty list.")
  @ApiResponse(responseCode = "200", description = "OK", useReturnTypeSchema = true)
  public PartnerFavouriteIds partnerFavouriteIds(JwtAuthenticationToken a) {
    return partners.favouriteIds(id(a), sid(a), role(a));
  }

  @PutMapping(FAVOURITE)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(operationId = "addPartnerFavourite", summary = "Mark a partner as a favourite of the signed-in account",
      description = "Each MEMBER and each FAMILY_MEMBER account has its own favourites; the favourite is on the partner"
          + " as a whole (all its stores) and there is no maximum. Marking a favourite again changes nothing, so a"
          + " retry is safe. 404 PARTNER_NOT_FOUND for an unknown partner and for one members cannot see now (not"
          + " active, or without an active store). 400 for a malformed id.")
  @ApiResponse(responseCode = "204", description = "The partner is a favourite")
  @ApiResponse(responseCode = "404", description = "PARTNER_NOT_FOUND",
      content = @Content(mediaType = "application/json", schema = @Schema(ref = API_ERROR)))
  public void addPartnerFavourite(JwtAuthenticationToken a, @PathVariable UUID partnerId) {
    partners.add(id(a), sid(a), role(a), partnerId);
  }

  @DeleteMapping(FAVOURITE)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(operationId = "removePartnerFavourite", summary = "Remove a partner from the favourites of the signed-in account",
      description = "Always 204 for a signed-in account: afterwards the partner is not a favourite, whether it was one"
          + " or not, also for a partner that is suspended or terminated by now and for an unknown id. A retry is safe.")
  @ApiResponse(responseCode = "204", description = "The partner is not a favourite")
  public void removePartnerFavourite(JwtAuthenticationToken a, @PathVariable UUID partnerId) {
    partners.remove(id(a), sid(a), role(a), partnerId);
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }

  private static String role(JwtAuthenticationToken a) {
    return a.getToken().getClaimAsString("role");
  }
}
