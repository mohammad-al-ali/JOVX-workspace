package com.jovx.api.partners.service;

import com.jovx.api.partners.dto.PartnerDtos.*;
import com.jovx.api.partners.model.PartnerModels.*;
import com.jovx.api.partners.repository.PartnerRepository;
import com.jovx.api.security.api.*;
import java.math.BigDecimal;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.partners.model.PartnerContactPhone;
import com.jovx.api.partners.model.PartnerTiers;
import com.jovx.api.partners.model.StoreSocialLinks;
import com.jovx.api.common.storage.ImageStore;
import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import com.jovx.api.partners.api.PartnerListingChanged;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.context.annotation.Profile;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Stores and discount after registration (decision 2026-11-19, docs/partner-stores-plan-ar.md):
 * stores are added, edited, suspended and given hours by administration (partner.store.manage)
 * and by the owning Partner; any store may be suspended; the partner-wide minimum discount is
 * administration-only (partner.create).
 */
@Service
@Profile("local-postgres")
public class PartnerManagementService {
  static final String CREATE = "partner.create", STORES = "partner.store.manage", PIN_RESET = "partner.pin.reset",
      SUSPEND = "partner.suspend", TIER = "partner.tier.manage";
  /** Who may open the administration partner list and detail. */
  static final Set<String> READERS = Set.of(CREATE, STORES, SUSPEND, TIER);
  private final PartnerRepository repository;
  private final TransactionTemplate tx;
  private final AdministrationAccess admin;
  private final ActorAccess actors;
  private final AccountDirectory directory;
  private final PartnerAccountProvisioning accounts;
  private final Clock clock;
  private final ApplicationEventPublisher events;
  private final ImageStore images;

  public PartnerManagementService(
      PartnerRepository repository,
      @Qualifier("partnerTransactions") TransactionTemplate tx,
      AdministrationAccess admin,
      ActorAccess actors,
      AccountDirectory directory,
      PartnerAccountProvisioning accounts,
      Clock clock,
      ApplicationEventPublisher events,
      ImageStore images) {
    this.images = images;
    this.events = events;
    this.repository = repository;
    this.tx = tx;
    this.admin = admin;
    this.actors = actors;
    this.directory = directory;
    this.accounts = accounts;
    this.clock = clock;
  }

  // ---- administration ----

  /**
   * One page (default 20) of partners; the search matches the owner's name or login phone, or an
   * store name. Three queries per page regardless of size (no per-partner queries).
   */
  public List<PartnerSummary> list(
      UUID actor, UUID sid, String query, String status, int offset, int limit) {
    return list(actor, sid, query, status, null, offset, limit);
  }

  /** As above; {@code logoReview} (NONE, PENDING, APPROVED, REJECTED) keeps the partners with a store in that logo state. */
  public List<PartnerSummary> list(
      UUID actor, UUID sid, String query, String status, String logoReview, int offset, int limit) {
    return tx.execute(
        s -> {
          admin.requireAny(actor, sid, READERS);
          String search = query == null || query.isBlank() ? null : query.strip();
          List<UUID> owners =
              search == null ? List.of() : directory.search("PARTNER", search, 100);
          var today = PartnerTiers.today(clock);
          var page = repository.ownerPage(search, owners, status, logoReview, offset, limit);
          var accounts = directory.summaries(page.stream().map(OwnerListing::accountId).toList());
          return page.stream()
              .map(
                  o -> {
                    var account = accounts.get(o.accountId());
                    return new PartnerSummary(
                        o.id(),
                        o.accountId(),
                        account == null ? null : account.name(),
                        account == null ? null : account.phone(),
                        o.status(),
                        o.minimum(),
                        o.storeNames(),
                        o.storeCount(),
                        o.tierOn(today).name(),
                        o.expiresOn(today),
                        o.tierOn(today).pointsPercent(),
                        o.contactPhone());
                  })
              .toList();
        });
  }

  public PartnerDetail detail(UUID actor, UUID sid, UUID partner) {
    return tx.execute(
        s -> {
          admin.requireAny(actor, sid, READERS);
          return detail(owner(partner, false));
        });
  }

  public void discount(UUID actor, UUID sid, UUID partner, BigDecimal value) {
    tx.executeWithoutResult(
        s -> {
          admin.require(actor, sid, CREATE);
          var owner = owner(partner, true);
          new PartnerDiscount(value);
          if (value.stripTrailingZeros().scale() > 2)
            throw error(Kind.INVALID, "INVALID_DISCOUNT_PRECISION");
          repository.updateDiscount(owner.id(), value);
          events.publishEvent(new PartnerListingChanged());
          repository.audit(owner.id(), actor, "DISCOUNT_CHANGED", clock.instant());
        });
  }

  /**
   * Sets, changes or clears (null or blank) the partner's own contact phone, the number the member app opens on
   * WhatsApp. Administration only (partner.create, like the discount). The number is checked and stored as E.164
   * (400 INVALID_PHONE_NUMBER); the stores' own phones are never touched.
   */
  public PartnerContactPhoneView adminContactPhone(
      UUID actor, UUID sid, UUID partner, PartnerContactPhoneRequest request) {
    return tx.execute(
        s -> {
          admin.require(actor, sid, CREATE);
          return changeContactPhone(actor, owner(partner, true), request);
        });
  }

  /** The signed-in partner owner's own contact phone. */
  public PartnerContactPhoneView ownContactPhone(UUID actor, UUID sid) {
    return tx.execute(s -> new PartnerContactPhoneView(self(actor, sid, false).contactPhone()));
  }

  /**
   * The signed-in partner owner sets, changes or clears its own partner's contact phone. Only the owner (role
   * PARTNER): an employee has no such route, and the partner is always the one the account owns, never one named by
   * the caller, so another partner's number cannot be reached.
   */
  public PartnerContactPhoneView ownSetContactPhone(UUID actor, UUID sid, PartnerContactPhoneRequest request) {
    return tx.execute(s -> changeContactPhone(actor, self(actor, sid, true), request));
  }

  private PartnerContactPhoneView changeContactPhone(UUID actor, Owner owner, PartnerContactPhoneRequest request) {
    String phone = PartnerContactPhone.normalize(request.partnerContactPhone());
    // Asking for what is stored changes nothing: no write and no audit row. The number is not part of the listing
    // the shared caches derive from (PartnerListingChanged), and the public reads are not cached.
    if (Objects.equals(phone, owner.contactPhone())) return new PartnerContactPhoneView(phone);
    repository.setContactPhone(owner.id(), phone);
    repository.audit(owner.id(), actor, "CONTACT_PHONE_CHANGED", clock.instant());
    return new PartnerContactPhoneView(phone);
  }

  /**
   * Gives a partner (all its stores) a tier until the end of {@code expiresOn} in Damascus time, or makes it regular
   * at once ({@code tier} REGULAR, no date). Only SUPER_ADMIN or partner.tier.manage. The tier is not rewritten when
   * it expires: reads compare the date with today's. Extending the same tier keeps its start, which fixes the
   * partner's place in the daily rotation.
   */
  public void tier(UUID actor, UUID sid, UUID partner, String tierName, LocalDate expiresOn) {
    tx.executeWithoutResult(
        s -> {
          admin.require(actor, sid, TIER);
          var owner = owner(partner, true);
          if ("TERMINATED".equals(owner.status())) throw error(Kind.CONFLICT, "PARTNER_TERMINATED");
          final PartnerTier tier;
          try {
            tier = PartnerTier.valueOf(tierName);
          } catch (IllegalArgumentException | NullPointerException e) {
            throw error(Kind.INVALID, "INVALID_TIER");
          }
          var now = clock.instant();
          var today = PartnerTiers.today(clock);
          String failure = PartnerTiers.validateGrant(tier, expiresOn, today);
          if (failure != null) throw error(Kind.INVALID, failure);
          var inForce = owner.tierOn(today);
          var untilInForce = owner.expiresOn(today);
          String oldTier = inForce.featured() ? inForce.name() : null;
          // Asking for what already holds changes nothing: no history row, no audit, no listing change.
          if (tier == inForce && Objects.equals(expiresOn, untilInForce)) return;
          if (tier == PartnerTier.REGULAR) {
            repository.setTier(owner.id(), null, null, null);
            repository.insertTierChange(owner.id(), null, null, oldTier, untilInForce, actor, now);
          } else {
            // The same tier still in force keeps its start; anything else starts now.
            var since = inForce == tier && owner.tierSince() != null ? owner.tierSince() : now;
            repository.setTier(owner.id(), tier.name(), expiresOn, since);
            repository.insertTierChange(owner.id(), tier.name(), expiresOn, oldTier, untilInForce, actor, now);
          }
          events.publishEvent(new PartnerListingChanged());
          repository.audit(owner.id(), actor, "TIER_CHANGED", now);
        });
  }

  /**
   * Forgotten-PIN reset by SUPER_ADMIN or an ADMIN holding partner.pin.reset (partner.create alone
   * does not suffice). Every session of the partner is revoked; the new PIN is never echoed.
   */
  public void resetPin(UUID actor, UUID sid, UUID partner, String pin) {
    tx.executeWithoutResult(
        s -> {
          admin.require(actor, sid, PIN_RESET);
          var owner = owner(partner, true);
          accounts.resetPin(owner.accountId(), pin);
          repository.audit(owner.id(), actor, "PIN_RESET", clock.instant());
        });
  }

  public StoreCreatedResponse adminAddStore(UUID actor, UUID sid, UUID partner, StoreRequest request) {
    return tx.execute(
        s -> {
          admin.require(actor, sid, STORES);
          return addStore(actor, owner(partner, true), request);
        });
  }

  public void adminEditStore(
      UUID actor, UUID sid, UUID partner, UUID store, StoreRequest request) {
    tx.executeWithoutResult(
        s -> {
          admin.require(actor, sid, STORES);
          editStore(actor, owner(partner, true), store, request);
        });
  }

  public void adminStoreStatus(UUID actor, UUID sid, UUID partner, UUID store, String status) {
    tx.executeWithoutResult(
        s -> {
          admin.require(actor, sid, STORES);
          storeStatus(actor, owner(partner, true), store, status);
        });
  }

  public void adminStoreHours(
      UUID actor, UUID sid, UUID partner, UUID store, StoreHoursRequest request) {
    tx.executeWithoutResult(
        s -> {
          admin.require(actor, sid, STORES);
          storeHours(actor, owner(partner, true), store, request);
        });
  }

  // ---- owning partner ----

  public PartnerDetail profile(UUID actor, UUID sid) {
    return tx.execute(s -> detail(self(actor, sid, true)));
  }

  public StoreCreatedResponse ownAddStore(UUID actor, UUID sid, StoreRequest request) {
    return tx.execute(s -> addStore(actor, self(actor, sid, true), request));
  }

  public void ownEditStore(UUID actor, UUID sid, UUID store, StoreRequest request) {
    tx.executeWithoutResult(s -> editStore(actor, self(actor, sid, true), store, request));
  }

  public void ownStoreStatus(UUID actor, UUID sid, UUID store, String status) {
    tx.executeWithoutResult(s -> storeStatus(actor, self(actor, sid, true), store, status));
  }

  public void ownStoreHours(UUID actor, UUID sid, UUID store, StoreHoursRequest request) {
    tx.executeWithoutResult(s -> storeHours(actor, self(actor, sid, true), store, request));
  }

  // ---- shared rules ----

  private PartnerDetail detail(Owner owner) {
    var today = PartnerTiers.today(clock);
    var account = directory.summaries(List.of(owner.accountId())).get(owner.accountId());
    return new PartnerDetail(
        owner.id(),
        owner.accountId(),
        account == null ? null : account.name(),
        account == null ? null : account.phone(),
        owner.status(),
        owner.minimum(),
        repository.storeDetails(owner.id()).stream()
            .map(d -> d.withLogos(url(d.logoUrl()), url(d.pendingLogoUrl())))
            .toList(),
        repository.statusNote(owner.id()).map(Map.Entry::getKey).orElse(null),
        repository.statusNote(owner.id()).map(Map.Entry::getValue).orElse(null),
        owner.tierOn(today).name(),
        owner.expiresOn(today),
        owner.tierOn(today).pointsPercent(),
        owner.contactPhone());
  }

  private StoreCreatedResponse addStore(UUID actor, Owner owner, StoreRequest request) {
    var data = validated(request, null);
    // A pending partner's extra stores are activated together with the partner.
    String status = "ACTIVE".equals(owner.status()) ? "ACTIVE" : "PENDING";
    UUID store = UUID.randomUUID();
    repository.insertStore(store, owner.id(), data, status, clock.instant());
    if ("ACTIVE".equals(status)) events.publishEvent(new PartnerListingChanged());
    repository.audit(owner.id(), actor, "STORE_CREATED", clock.instant());
    return new StoreCreatedResponse(store, status);
  }

  private void editStore(UUID actor, Owner owner, UUID store, StoreRequest request) {
    if (repository.lockStore(store, owner.id()).isEmpty())
      throw error(Kind.NOT_FOUND, "STORE_NOT_FOUND");
    // Contact phone is independent of the login phone; this never touches credentials.
    // The store may keep a category hidden since; it cannot move into a hidden one.
    repository.updateStore(store, validated(request, repository.storeCategory(store).orElse(null)));
    events.publishEvent(new PartnerListingChanged());
    repository.audit(owner.id(), actor, "STORE_UPDATED", clock.instant());
  }

  /** Any store may be suspended; employees assigned only to suspended stores cannot log in. */
  private void storeStatus(UUID actor, Owner owner, UUID store, String status) {
    var current =
        repository
            .lockStore(store, owner.id())
            .orElseThrow(() -> error(Kind.NOT_FOUND, "STORE_NOT_FOUND"));
    if (current.equals(status)) return;
    if ("PENDING".equals(current))
      throw error(Kind.CONFLICT, "STORE_PENDING_ACTIVATION");
    repository.setStoreStatus(store, status);
    events.publishEvent(new PartnerListingChanged());
    repository.audit(
        owner.id(),
        actor,
        "ACTIVE".equals(status) ? "STORE_REACTIVATED" : "STORE_SUSPENDED",
        clock.instant());
  }

  private void storeHours(UUID actor, Owner owner, UUID store, StoreHoursRequest request) {
    if (repository.lockStore(store, owner.id()).isEmpty())
      throw error(Kind.NOT_FOUND, "STORE_NOT_FOUND");
    final List<StoreHours> week;
    try {
      week =
          request.days().stream()
              .map(
                  d ->
                      new StoreHours(
                          d.weekday(),
                          d.closed(),
                          d.opensAt() == null ? null : LocalTime.parse(d.opensAt()),
                          d.closesAt() == null ? null : LocalTime.parse(d.closesAt())))
              .toList();
    } catch (java.time.format.DateTimeParseException ex) {
      throw error(Kind.INVALID, "INVALID_STORE_HOURS");
    }
    String failure = StoreHours.validateWeek(week);
    if (failure != null) throw error(Kind.INVALID, failure);
    repository.replaceHours(store, week);
    repository.audit(owner.id(), actor, "STORE_HOURS_CHANGED", clock.instant());
  }

  /**
   * Normalizes optional text and checks references, map point and name. {@code current} is the store's category now
   * (null for a new store): it is accepted even when hidden; any other category must be visible.
   */
  private StoreData validated(StoreRequest request, UUID current) {
    StoreData data =
        new StoreData(
            request.name() == null ? null : request.name().strip(),
            request.categoryId(),
            request.cityId(),
            request.addressId(),
            optional(request.addressDetails()),
            optional(request.contactPhone()),
            request.latitude(),
            request.longitude(),
            optional(request.description()),
            null,
            null,
            null);
    var instagram = StoreSocialLinks.instagram(request.instagramUrl());
    var facebook = StoreSocialLinks.facebook(request.facebookUrl());
    var website = StoreSocialLinks.website(request.websiteUrl());
    for (var link : List.of(instagram, facebook, website))
      if (link.failure() != null) throw error(Kind.INVALID, link.failure());
    data = new StoreData(data.name(), data.categoryId(), data.cityId(), data.addressId(), data.addressDetails(),
        data.contactPhone(), data.latitude(), data.longitude(), data.description(), instagram.value(),
        facebook.value(), website.value());
    String failure = data.validate();
    if (failure != null) throw error(Kind.INVALID, failure);
    requireCategory(data.categoryId(), current);
    requireLocation(data.cityId(), data.addressId());
    return data;
  }

  private Owner owner(UUID partner, boolean lock) {
    var owner = lock ? repository.lockOwner(partner) : repository.findOwner(partner);
    return owner.orElseThrow(() -> error(Kind.NOT_FOUND, "PARTNER_NOT_FOUND"));
  }

  private Owner self(UUID actor, UUID sid, boolean lock) {
    actors.requireRole(actor, sid, "PARTNER");
    return repository
        .activeOwner(actor, lock)
        .orElseThrow(() -> error(Kind.FORBIDDEN, "FORBIDDEN"));
  }

  private void requireCategory(UUID category, UUID current) {
    boolean ok = category != null && category.equals(current)
        ? repository.categoryExists(category)
        : repository.categoryChoosable(category);
    if (!ok)
      throw error(Kind.INVALID, "INVALID_LOCATION_OR_CATEGORY");
  }

  private void requireLocation(UUID city, UUID address) {
    if (!repository.addressBelongsToCity(address, city))
      throw error(Kind.INVALID, "INVALID_LOCATION_OR_CATEGORY");
  }

  private String url(String key) {
    return key == null ? null : images.publicUrl(key);
  }

  private static String optional(String value) {
    return value == null || value.isBlank() ? null : value.strip();
  }

  private static DomainException error(Kind status, String code) {
    return new DomainException(status, code);
  }
}
