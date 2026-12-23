package com.jovx.api.partners.model;

import java.math.BigDecimal;
import com.jovx.api.partners.api.PartnerTier;
import io.swagger.v3.oas.annotations.media.Schema;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.*;

/**
 * Partner domain (decision 2026-11-19): a partner owns one or more stores. A store is one place
 * with its own name, category, location, optional contact, map point, description, logo and
 * weekly hours. Products (later phase) belong to exactly one store.
 */
public final class PartnerModels {
  private PartnerModels() {}

  /**
   * "tier", "tierUntil" and "tierSince" are the stored values (all null for a regular partner); use
   * {@link PartnerTiers#effective} with today's date to learn the tier in force. "contactPhone" is the partner's own
   * contact phone in E.164 (the WhatsApp number), null while it has none.
   */
  public record Owner(
      UUID id,
      UUID accountId,
      String status,
      BigDecimal minimum,
      String tier,
      LocalDate tierUntil,
      Instant tierSince,
      @Schema(types = {"string", "null"}) String contactPhone) {
    /** The tier in force on {@code today}; the stored one is ignored after its last day. */
    public PartnerTier tierOn(LocalDate today) {
      return PartnerTiers.effective(tier, tierUntil, today);
    }

    /** The last day of the tier in force, or null when the partner is regular. */
    public LocalDate expiresOn(LocalDate today) {
      return tierOn(today).featured() ? tierUntil : null;
    }
  }

  /** One row of the administration partner list, built by a single aggregate query. */
  public record OwnerListing(
      UUID id,
      UUID accountId,
      String status,
      BigDecimal minimum,
      List<String> storeNames,
      int storeCount,
      String tier,
      LocalDate tierUntil,
      Instant tierSince,
      String contactPhone) {
    public PartnerTier tierOn(LocalDate today) {
      return PartnerTiers.effective(tier, tierUntil, today);
    }

    public LocalDate expiresOn(LocalDate today) {
      return tierOn(today).featured() ? tierUntil : null;
    }
  }

  /** An active store as offered to the owner when assigning employees. */
  public record StoreRef(UUID id, String name) {}

  public record Reference(UUID id, String name) {}

  public record Address(UUID id, UUID cityId, String name) {}

  /** Default city and neighborhood preselected in forms and the public directory filter. */
  public record LocationDefaults(UUID cityId, String cityName, UUID addressId, String addressName) {}

  /** What a store says about itself; validated by {@link #validate()} before any write. */
  public record StoreData(
      String name,
      UUID categoryId,
      UUID cityId,
      UUID addressId,
      String addressDetails,
      String contactPhone,
      BigDecimal latitude,
      BigDecimal longitude,
      String description,
      String instagramUrl,
      String facebookUrl,
      String websiteUrl) {
    /** Without links: null keeps the stored ones (an edit) or leaves them empty (a new store). */
    public StoreData(String name, UUID categoryId, UUID cityId, UUID addressId, String addressDetails,
        String contactPhone, BigDecimal latitude, BigDecimal longitude, String description) {
      this(name, categoryId, cityId, addressId, addressDetails, contactPhone, latitude, longitude, description,
          null, null, null);
    }

    /** @return the failure code, or null when the data is acceptable. */
    public String validate() {
      if (name == null || name.isBlank()) return "INVALID_STORE_NAME";
      if ((latitude == null) != (longitude == null)) return "INVALID_MAP_POINT";
      if (latitude != null
          && (latitude.abs().compareTo(new BigDecimal("90")) > 0
              || longitude.abs().compareTo(new BigDecimal("180")) > 0)) return "INVALID_MAP_POINT";
      return null;
    }
  }

  /**
   * Opening hours of one weekday (ISO: 1 = Monday ... 7 = Sunday), Damascus local time.
   * A closing time earlier than the opening time means the store closes after midnight. opensAt and closesAt are
   * null on a closed day.
   */
  public record StoreHours(int weekday, boolean closed, @Schema(types = {"string", "null"}) LocalTime opensAt,
      @Schema(types = {"string", "null"}) LocalTime closesAt) {
    /** @return the failure code for a full week, or null when all seven days are valid. */
    public static String validateWeek(List<StoreHours> week) {
      if (week == null || week.size() != 7) return "INVALID_STORE_HOURS";
      var seen = new HashSet<Integer>();
      for (var day : week) {
        if (day.weekday() < 1 || day.weekday() > 7 || !seen.add(day.weekday()))
          return "INVALID_STORE_HOURS";
        if (day.closed() ? (day.opensAt() != null || day.closesAt() != null)
            : (day.opensAt() == null || day.closesAt() == null || day.opensAt().equals(day.closesAt())))
          return "INVALID_STORE_HOURS";
      }
      return null;
    }
  }

  public record StoreDetail(
      UUID id,
      String name,
      UUID categoryId,
      String categoryName,
      UUID cityId,
      String cityName,
      UUID addressId,
      String addressName,
      String addressDetails,
      String contactPhone,
      BigDecimal latitude,
      BigDecimal longitude,
      String description,
      @Schema(types = {"string", "null"}, description = "The approved logo members see; null while the store has none.")
      String logoUrl,
      @Schema(types = {"string", "null"}, description = "A new logo waiting for administration; null when none waits."
          + " Not public until approved.")
      String pendingLogoUrl,
      @Schema(allowableValues = {"NONE", "PENDING", "APPROVED", "REJECTED"},
          description = "NONE: nothing submitted; PENDING: waits for administration; APPROVED: the last submission was"
              + " approved; REJECTED: the last submission was refused (see logoReviewReason).")
      String logoReviewStatus,
      @Schema(types = {"string", "null"}, description = "Why the last submission was refused; only with REJECTED.")
      String logoReviewReason,
      @Schema(types = {"string", "null"}) String instagramUrl,
      @Schema(types = {"string", "null"}) String facebookUrl,
      @Schema(types = {"string", "null"}) String websiteUrl,
      String status,
      List<StoreHours> hours) {
    /** The repository reads object keys into the two logo fields; the service turns them into URLs. */
    public StoreDetail withLogos(String logo, String pending) {
      return new StoreDetail(id, name, categoryId, categoryName, cityId, cityName, addressId, addressName,
          addressDetails, contactPhone, latitude, longitude, description, logo, pending, logoReviewStatus,
          logoReviewReason, instagramUrl, facebookUrl, websiteUrl, status, hours);
    }
  }

  /** What the logo review of one store looks like: the keys are stored object keys, never sent to a client. */
  public record StoreLogoState(String logoKey, String pendingLogoKey, String reviewStatus, String reviewReason,
      String storeName, String storeStatus) {}

  public record EmployeeAssignment(UUID userId, Set<UUID> storeIds) {}

  public record PartnerDiscount(BigDecimal minimum) {
    public PartnerDiscount {
      valid(minimum);
    }

    public void requireAllowed(BigDecimal productDiscount) {
      valid(productDiscount);
      if (productDiscount.compareTo(minimum) < 0)
        throw new IllegalArgumentException("DISCOUNT_BELOW_PARTNER_MINIMUM");
    }

    private static void valid(BigDecimal value) {
      if (value == null || value.signum() < 0 || value.compareTo(new BigDecimal("100")) > 0)
        throw new IllegalArgumentException("INVALID_DISCOUNT");
    }
  }

  /** Guest directory entry: one active store of an active partner. No owner or login data. */
  public record PublicStore(
      UUID id,
      String name,
      String category,
      BigDecimal discountPercent,
      String contactPhone,
      UUID cityId,
      String cityName,
      String addressName,
      String addressDetails,
      BigDecimal latitude,
      BigDecimal longitude,
      String description,
      List<StoreHours> hours,
      @Schema(types = {"string", "null"}) String logoUrl,
      @Schema(types = {"string", "null"}) String instagramUrl,
      @Schema(types = {"string", "null"}) String facebookUrl,
      @Schema(types = {"string", "null"}) String websiteUrl) {}

  /**
   * One active store of an active partner as the public directory ranks it. "tier" is the tier in force today;
   * "tierSince" is when the partner entered it (null for regular partners). "partnerContactPhone" is the partner's
   * own contact phone in E.164 (the WhatsApp number), null while it has none; "contactPhone" is the store's.
   */
  public record DirectoryStore(
      UUID id,
      UUID partnerId,
      String name,
      UUID categoryId,
      String category,
      BigDecimal discountPercent,
      PartnerTier tier,
      Instant tierSince,
      String contactPhone,
      UUID cityId,
      String cityName,
      String addressName,
      String addressDetails,
      BigDecimal latitude,
      BigDecimal longitude,
      String description,
      String partnerContactPhone,
      String logoKey,
      String instagramUrl,
      String facebookUrl,
      String websiteUrl) {
    /** A store without logo and links. */
    public DirectoryStore(UUID id, UUID partnerId, String name, UUID categoryId, String category,
        BigDecimal discountPercent, PartnerTier tier, Instant tierSince, String contactPhone, UUID cityId,
        String cityName, String addressName, String addressDetails, BigDecimal latitude, BigDecimal longitude,
        String description, String partnerContactPhone) {
      this(id, partnerId, name, categoryId, category, discountPercent, tier, tierSince, contactPhone, cityId,
          cityName, addressName, addressDetails, latitude, longitude, description, partnerContactPhone, null, null,
          null, null);
    }
  }

  /** A directory row as stored: the tier columns are raw, the expiry is applied by the service. */
  public record DirectoryRow(
      UUID id,
      UUID partnerId,
      String name,
      UUID categoryId,
      String category,
      BigDecimal discountPercent,
      String tier,
      LocalDate tierUntil,
      Instant tierSince,
      String contactPhone,
      UUID cityId,
      String cityName,
      String addressName,
      String addressDetails,
      BigDecimal latitude,
      BigDecimal longitude,
      String description,
      String partnerContactPhone,
      String logoKey,
      String instagramUrl,
      String facebookUrl,
      String websiteUrl) {
    /** A row without logo and links. */
    public DirectoryRow(UUID id, UUID partnerId, String name, UUID categoryId, String category,
        BigDecimal discountPercent, String tier, LocalDate tierUntil, Instant tierSince, String contactPhone,
        UUID cityId, String cityName, String addressName, String addressDetails, BigDecimal latitude,
        BigDecimal longitude, String description, String partnerContactPhone) {
      this(id, partnerId, name, categoryId, category, discountPercent, tier, tierUntil, tierSince, contactPhone,
          cityId, cityName, addressName, addressDetails, latitude, longitude, description, partnerContactPhone, null,
          null, null, null);
    }
  }
}
