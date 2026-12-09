package com.jovx.api.partners.api;

import java.math.BigDecimal;
import java.util.*;

/** Read-only partner facts for other modules (wallets, catalog, sales). Never exposes owner credentials. */
public interface PartnerLookup {
  /** The partner owned by a PARTNER account, whatever its status. */
  Optional<PartnerRef> ownedBy(UUID account);

  /** The partner that employs a PARTNER_EMPLOYEE account. */
  Optional<PartnerRef> employerOf(UUID employeeAccount);

  Optional<PartnerRef> byId(UUID partnerId);

  /** One read for many partners; an unknown id has no entry. */
  Map<UUID, PartnerRef> byIds(Collection<UUID> partnerIds);

  /** The PARTNER account that owns the partner (notifications go to the owner only, decision 31). */
  Optional<UUID> ownerAccount(UUID partnerId);

  /** Every partner, for administration lists. */
  List<PartnerRef> all();

  /** One store, whatever its status. */
  Optional<StoreRef> store(UUID storeId);

  /** Every store of a partner. */
  List<StoreRef> stores(UUID partnerId);

  /** Stores members and guests may browse: active stores of active partners, with the partner minimum. */
  List<ListedStore> listedStores();

  /**
   * Partners whose name matches a search text, whatever their status: a partner's name is its store names joined,
   * so a partner matches when one of its store names contains the text, both Arabic normalized ({@code jovx_ar_norm},
   * as the public stores search). Pass the text as typed; a text that normalizes to nothing matches no partner.
   */
  Set<UUID> partnersNamed(String text);

  /** Stores a PARTNER_EMPLOYEE is assigned to. */
  Set<UUID> employeeStores(UUID employeeAccount);

  /**
   * Partners with a store members may browse (in the city, or anywhere when null), each once, in today's order of
   * the public stores list: gold, silver and bronze in their daily turns, then regular partners by store name.
   */
  List<RankedPartner> dailyOrder(UUID cityId);

  /**
   * One partner in {@link #dailyOrder(UUID)}. tier: the tier in force today. homeFeatured: the partner has a card
   * in today's Home "featured partners" section for the same city.
   */
  record RankedPartner(UUID partnerId, PartnerTier tier, boolean homeFeatured) {}

  /**
   * status: PENDING, ACTIVE or SUSPENDED. name: the partner's store names joined. tier: the tier in force today
   * ({@link PartnerTier#REGULAR} for none or an expired one); tierExpiresOn: its last day, null when regular.
   */
  record PartnerRef(
      UUID id,
      String status,
      String name,
      BigDecimal minimumDiscountPercent,
      PartnerTier tier,
      java.time.LocalDate tierExpiresOn) {
    public boolean active() {
      return "ACTIVE".equals(status);
    }
  }

  /** status: PENDING, ACTIVE or SUSPENDED. */
  record StoreRef(UUID id, UUID partnerId, String name, String status) {
    public boolean active() {
      return "ACTIVE".equals(status);
    }
  }

  /** tier: the partner's tier in force today. */
  record ListedStore(
      UUID id,
      UUID partnerId,
      String name,
      UUID cityId,
      String cityName,
      BigDecimal minimumDiscountPercent,
      PartnerTier tier) {}
}
