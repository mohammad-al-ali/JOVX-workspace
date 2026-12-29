package com.jovx.api.partners.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import com.jovx.api.partners.model.PartnerModels.*;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.math.BigDecimal;
import java.util.*;

public final class PartnerDtos {
  private PartnerDtos() {}

  public record CreateEmployeeRequest(
      @NotBlank @Size(max = 200) String name,
      @NotBlank @Size(max = 64) String phone,
      @NotNull @Pattern(regexp = "[0-9]{6}") String pin,
      @NotEmpty @Size(max = 200) Set<@NotNull UUID> storeIds,
      @NotNull @Size(max = 100) Set<@NotBlank String> permissions) {
    @Override
    public String toString() {
      return "EmployeeCommand[credentials redacted]";
    }
  }

  public record EmployeePermissionsRequest(
      @NotNull @Size(max = 100) Set<@NotBlank String> permissions) {}

  /** The partner's first store is created with the account; both stay PENDING until activation. */
  public record RegisterPartnerRequest(
      @NotBlank @Size(max = 200) String userName,
      @NotBlank @Size(max = 200) String storeName,
      @NotNull UUID categoryId,
      @NotBlank @Size(max = 64) String phone,
      @NotNull @Pattern(regexp = "[0-9]{6}") String pin,
      @NotNull @DecimalMin("0") @DecimalMax("100") @Digits(integer = 3, fraction = 2)
          BigDecimal discountPercent,
      @NotNull UUID cityId,
      @NotNull UUID addressId,
      @Size(max = 500) String addressDetails,
      @Size(max = 64) String contactPhone,
      @Schema(types = {"string", "null"}, example = "0944123456",
          description = "Optional. The partner's own contact phone, the number the member app opens on WhatsApp"
              + " (not the login phone and not the first store's contactPhone). Typed as a Syrian number or with a"
              + " country code; stored as E.164. Null or blank: none. 400 INVALID_PHONE_NUMBER when invalid.")
      @Size(max = 64) String partnerContactPhone) {
    @Override
    public String toString() {
      return "PartnerRegistration.Command[credentials redacted]";
    }
  }

  public record EmployeeCreatedResponse(
      UUID userId,
      String role,
      String status,
      String relatedEntity,
      UUID relatedId,
      Set<UUID> storeIds,
      Set<String> permissions) {}

  /** Active stores only (for employee assignment); empty when every store is suspended. */
  public record PartnerContextResponse(
      UUID partnerId,
      BigDecimal minimumDiscountPercent,
      List<StoreRef> stores,
      String tier,
      java.time.LocalDate tierExpiresOn,
      int pointsPercent) {}

  /** owner=true holds every partner permission; an employee gets its explicit grants only. */
  public record WorkspaceResponse(
      UUID partnerId,
      boolean owner,
      BigDecimal minimumDiscountPercent,
      List<StoreRef> stores,
      Set<String> permissions,
      String tier,
      java.time.LocalDate tierExpiresOn,
      int pointsPercent) {}

  public record PartnerCreatedResponse(UUID partnerId, UUID accountId, UUID storeId, String status) {}

  /** defaults is null until administration chooses a default city and neighborhood. */
  public record ReferenceDataResponse(
      List<Reference> cities,
      List<Address> addresses,
      List<Reference> categories,
      LocationDefaultsView defaults) {}

  public record LocationDefaultsRequest(@NotNull UUID cityId, @NotNull UUID addressId) {}

  public record LocationDefaultsView(
      UUID cityId, String cityName, UUID addressId, String addressName) {
    public static LocationDefaultsView of(LocationDefaults d) {
      return new LocationDefaultsView(d.cityId(), d.cityName(), d.addressId(), d.addressName());
    }
  }

  public record ReferenceRequest(@NotBlank @Size(max = 200) String name) {}

  public record AddressRequest(@NotNull UUID cityId, @NotBlank @Size(max = 200) String name) {}

  public record PartnerSummary(
      UUID partnerId,
      UUID accountId,
      String ownerName,
      String phone,
      String status,
      BigDecimal minimumDiscountPercent,
      List<String> storeNames,
      int storeCount,
      String tier,
      java.time.LocalDate tierExpiresOn,
      int pointsPercent,
      @Schema(types = {"string", "null"}, example = "+963944123456",
          description = "The partner's own contact phone in E.164 (the WhatsApp number); null while it has none.")
      String partnerContactPhone) {}

  public record PartnerDetail(
      UUID partnerId,
      UUID accountId,
      String ownerName,
      String phone,
      String status,
      BigDecimal minimumDiscountPercent,
      List<StoreDetail> stores,
      String statusReason,
      java.time.Instant statusChangedAt,
      String tier,
      java.time.LocalDate tierExpiresOn,
      int pointsPercent,
      @Schema(types = {"string", "null"}, example = "+963944123456",
          description = "The partner's own contact phone in E.164 (the WhatsApp number); null while it has none."
              + " The stores keep their own contactPhone.")
      String partnerContactPhone) {}

  /**
   * Set, change or clear the partner's own contact phone. Null or blank clears it. Typed as a Syrian number or with a
   * country code; stored as E.164.
   */
  public record PartnerContactPhoneRequest(
      @Schema(types = {"string", "null"}, example = "0944123456") @Size(max = 64) String partnerContactPhone) {}

  /** The partner's own contact phone as stored (E.164), null while it has none. */
  public record PartnerContactPhoneView(
      @Schema(types = {"string", "null"}, example = "+963944123456") String partnerContactPhone) {}

  /** status: ACTIVE or SUSPENDED; a reason is required to suspend. */
  public record PartnerStatusRequest(
      @NotNull @Pattern(regexp = "ACTIVE|SUSPENDED") String status, @Size(max = 300) String reason) {}

  public record TerminationRequest(@NotBlank @Size(max = 300) String reason) {}

  /** Administration suspends or lifts its own suspension of a partner employee. */
  public record EmployeeAdminStatusRequest(
      @NotNull @Pattern(regexp = "ACTIVE|SUSPENDED") String status, @Size(max = 300) String reason) {}

  /**
   * tier: GOLD, SILVER, BRONZE or REGULAR. expiresOn (YYYY-MM-DD, the last day in Damascus time) is required for
   * a tier and refused for REGULAR, which takes effect at once.
   */
  public record TierRequest(@NotNull @Pattern(regexp = "GOLD|SILVER|BRONZE|REGULAR") String tier,
      java.time.LocalDate expiresOn) {}

  public record DiscountRequest(
      @NotNull @DecimalMin("0") @DecimalMax("100") @Digits(integer = 3, fraction = 2)
          BigDecimal discountPercent) {}

  /**
   * Create or edit a store. Optional fields: null or blank clears them. contactPhone is independent
   * of the login phone. latitude and longitude are given together or not at all.
   *
   * <p>instagramUrl, facebookUrl and websiteUrl (owner decision 2026-12-23) are the exception: on an edit, a field that
   * is absent or null keeps the stored link, an empty (or blank) string clears it, anything else replaces it. On a new
   * store absent, null and empty all mean none. Links are trimmed, up to 300 characters, http or https; Instagram must
   * be on instagram.com, Facebook on facebook.com, fb.com or fb.me (subdomains allowed), a website on any public host
   * name (no localhost, address or private name), none with user information. 400 INVALID_INSTAGRAM_URL,
   * INVALID_FACEBOOK_URL or INVALID_WEBSITE_URL.
   */
  public record StoreRequest(
      @NotBlank @Size(max = 200) String name,
      @NotNull UUID categoryId,
      @NotNull UUID cityId,
      @NotNull UUID addressId,
      @Size(max = 500) String addressDetails,
      @Size(max = 64) String contactPhone,
      @DecimalMin("-90") @DecimalMax("90") @Digits(integer = 2, fraction = 6) BigDecimal latitude,
      @DecimalMin("-180") @DecimalMax("180") @Digits(integer = 3, fraction = 6) BigDecimal longitude,
      @Size(max = 1000) String description,
      @Schema(types = {"string", "null"}, maxLength = 300, example = "https://www.instagram.com/mystore",
          description = "Absent or null keeps the stored link on an edit; empty clears it.") String instagramUrl,
      @Schema(types = {"string", "null"}, maxLength = 300, example = "https://www.facebook.com/mystore",
          description = "Absent or null keeps the stored link on an edit; empty clears it.") String facebookUrl,
      @Schema(types = {"string", "null"}, maxLength = 300, example = "https://mystore.example.com",
          description = "Absent or null keeps the stored link on an edit; empty clears it.") String websiteUrl) {
    public StoreData data() {
      return new StoreData(
          name, categoryId, cityId, addressId, addressDetails, contactPhone, latitude, longitude,
          description, instagramUrl, facebookUrl, websiteUrl);
    }
  }

  /**
   * The logo of one store as its owner and administration see it. logoUrl is the approved logo members see (null
   * while none); pendingLogoUrl waits for administration and is not public; logoReviewStatus is NONE, PENDING,
   * APPROVED (the last submission was approved) or REJECTED, with logoReviewReason then.
   */
  public record StoreLogoView(
      UUID storeId,
      @Schema(types = {"string", "null"}) String logoUrl,
      @Schema(types = {"string", "null"}) String pendingLogoUrl,
      @Schema(allowableValues = {"NONE", "PENDING", "APPROVED", "REJECTED"}) String logoReviewStatus,
      @Schema(types = {"string", "null"}) String logoReviewReason) {}

  /** {@code pendingLogoUrl}: the waiting logo the reviewer saw, as the store read returned it. */
  public record LogoApprovalRequest(@NotBlank @Size(max = 1000) String pendingLogoUrl) {}

  /** Why a pending logo is refused (shown to the partner), and which waiting logo the reviewer saw. */
  public record LogoRejectionRequest(
      @NotBlank @Size(max = 300) String reason, @NotBlank @Size(max = 1000) String pendingLogoUrl) {}

  public record StoreCreatedResponse(UUID storeId, String status) {}

  /** One weekday; times are "HH:mm" and omitted when closed. Close before open = after midnight. */
  public record DayHours(
      @NotNull @Min(1) @Max(7) Integer weekday,
      boolean closed,
      @Pattern(regexp = "([01][0-9]|2[0-3]):[0-5][0-9]") String opensAt,
      @Pattern(regexp = "([01][0-9]|2[0-3]):[0-5][0-9]") String closesAt) {}

  /** The whole week, exactly seven days, replaces the previous hours. */
  public record StoreHoursRequest(@NotNull @Size(min = 7, max = 7) List<@NotNull @Valid DayHours> days) {}

  public record StatusRequest(@NotNull @Pattern(regexp = "ACTIVE|SUSPENDED") String status) {}

  public record EmployeeView(
      UUID userId,
      String name,
      String phone,
      String status,
      Set<UUID> storeIds,
      Set<String> permissions,
      boolean suspendedByAdministration,
      String administrationReason) {}

  public record EmployeePinRequest(@NotNull @Pattern(regexp = "[0-9]{6}") String pin) {
    @Override
    public String toString() {
      return "EmployeePin[redacted]";
    }
  }

  public record EmployeeStoresRequest(@NotEmpty @Size(max = 200) Set<@NotNull UUID> storeIds) {}

  /**
   * One store of the public stores list. tier is GOLD, SILVER, BRONZE or REGULAR; pointsPercent is the least
   * percent of the price a member earns there. logoUrl is the logo administration approved (a new one is not shown
   * before it approves it), null while there is none; instagramUrl, facebookUrl and websiteUrl may be null. logoUrl, contactPhone, addressDetails, latitude, longitude
   * (both or neither) and description may be null. distanceMeters is set when the request gave lat and lng
   * and the store has a map point; null otherwise. whatsappPhone is the PARTNER's own contact phone in E.164 form
   * ({@code +9639...}) for a "wa.me" link, as stored (it is normalized when written, owner decision 2026-12-16);
   * null when the partner has none, and then the app shows no WhatsApp button. It is never the partner's login phone
   * and not the store's phone: contactPhone is the store's, sent as stored. partnerId is the partner that owns the
   * store (its ratings are
   * at GET /api/v1/public/partners/{partnerId}/ratings); ratingAverage (stars, one decimal) is null while the
   * partner has no visible rating and ratingCount is then 0. The three are always sent; they are marked nullable
   * so that a client generated before them keeps working. whatsappPhone is always sent too, and is nullable for
   * the same reason.
   */
  public record PublicStoreItem(
      UUID id,
      String name,
      UUID categoryId,
      String category,
      BigDecimal discountPercent,
      String tier,
      int pointsPercent,
      @Schema(types = {"string", "null"}) String logoUrl,
      @Schema(types = {"string", "null"}) String contactPhone,
      @Schema(types = {"string", "null"}, example = "+963944123456",
          description = "The partner's own contact phone in E.164 form, ready for https://wa.me/ (without the plus). Null"
              + " when the partner has none. Never the partner's login phone and not the store's contactPhone.")
      String whatsappPhone,
      @Schema(types = {"string", "null"}, description = "The store's Instagram link; null when it has none.")
      String instagramUrl,
      @Schema(types = {"string", "null"}, description = "The store's Facebook link; null when it has none.")
      String facebookUrl,
      @Schema(types = {"string", "null"}, description = "The store's website; null when it has none.")
      String websiteUrl,
      UUID cityId,
      String cityName,
      String addressName,
      @Schema(types = {"string", "null"}) String addressDetails,
      @Schema(types = {"number", "null"}) BigDecimal latitude,
      @Schema(types = {"number", "null"}) BigDecimal longitude,
      @Schema(types = {"string", "null"}) String description,
      List<StoreHours> hours,
      @Schema(types = {"integer", "null"}) Integer distanceMeters,
      @Schema(types = {"string", "null"}, format = "uuid") UUID partnerId,
      @Schema(types = {"number", "null"}) BigDecimal ratingAverage,
      @Schema(types = {"integer", "null"}, format = "int32") Integer ratingCount,
      @JsonInclude(JsonInclude.Include.NON_NULL)
      @Schema(description = "Whether the signed-in account marked the store's partner as a favourite (so every store"
          + " of a favourite partner is one). Only GET /member/stores sends it; GET /public/stores leaves it out.")
      Boolean favourite) {}

  /** day: the Damascus date that decides the daily order of featured partners. */
  public record PublicStorePage(
      long total, int offset, int limit, java.time.LocalDate day, List<PublicStoreItem> items) {}

  /**
   * One card per featured partner: its first store, and how many stores it has among those listed. logoUrl may
   * be null. partnerId, ratingAverage and ratingCount as in {@link PublicStoreItem}. distanceMeters: whole metres from
   * the position the caller sent to the nearest of the stores this card stands for that has a map point; null without
   * a position or when none has one. whatsappPhone is the partner's own contact phone in E.164, as in
   * {@link PublicStoreItem}; null when the partner has none.
   */
  public record FeaturedPartnerItem(
      UUID storeId,
      String name,
      UUID categoryId,
      String category,
      BigDecimal discountPercent,
      String tier,
      int pointsPercent,
      @Schema(types = {"string", "null"}) String logoUrl,
      UUID cityId,
      String cityName,
      int storeCount,
      @Schema(types = {"string", "null"}, format = "uuid") UUID partnerId,
      @Schema(types = {"number", "null"}) BigDecimal ratingAverage,
      @Schema(types = {"integer", "null"}, format = "int32") Integer ratingCount,
      @Schema(types = {"integer", "null"}) Integer distanceMeters,
      @Schema(types = {"string", "null"}, example = "+963944123456",
          description = "The partner's own contact phone in E.164 form, ready for https://wa.me/ (without the plus). Null"
              + " when the partner has none.")
      String whatsappPhone) {}

  public record FeaturedPartnerList(List<FeaturedPartnerItem> items) {}

  /**
   * The partners the signed-in account marked as favourites, whatever the partner's status now, ordered by the id
   * as text. Empty when the account marked none.
   */
  public record PartnerFavouriteIds(List<UUID> partnerIds) {}
}
