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
      String description) {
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
      String logoKey,
      String status,
      List<StoreHours> hours) {}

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
      List<StoreHours> hours) {}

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
      String partnerContactPhone) {}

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
      String partnerContactPhone) {}
}
