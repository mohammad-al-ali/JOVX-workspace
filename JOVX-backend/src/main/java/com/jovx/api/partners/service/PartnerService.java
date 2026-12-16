package com.jovx.api.partners.service;

import com.jovx.api.security.api.*;
import com.jovx.api.partners.dto.PartnerDtos.*;
import com.jovx.api.partners.model.PartnerModels.*;
import com.jovx.api.partners.repository.PartnerRepository;
import com.jovx.api.partners.repository.ReferenceDefaultsRepository;
import com.jovx.api.partners.model.PartnerContactPhone;
import com.jovx.api.partners.model.PartnerTiers;
import java.time.Clock;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import com.jovx.api.partners.api.PartnerAwaitingActivation;
import com.jovx.api.partners.api.PartnerListingChanged;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.context.annotation.Profile;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

@Service
@Profile("local-postgres")
public class PartnerService {
  private final PartnerRepository repository;
  private final ReferenceDefaultsRepository defaults;
  private final TransactionTemplate tx;
  private final PartnerAccountProvisioning accounts;
  private final AdministrationAccess access;
  private final Clock clock;
  private final ApplicationEventPublisher events;

  public PartnerService(
      PartnerRepository repository,
      ReferenceDefaultsRepository defaults,
      @Qualifier("partnerTransactions") TransactionTemplate tx,
      PartnerAccountProvisioning accounts,
      AdministrationAccess access,
      Clock clock,
      ApplicationEventPublisher events) {
    this.events = events;
    this.repository = repository;
    this.defaults = defaults;
    this.tx = tx;
    this.accounts = accounts;
    this.access = access;
    this.clock = clock;
  }

  public PartnerCreatedResponse create(UUID actor, UUID session, RegisterPartnerRequest request) {
    return tx.execute(
        s -> {
          access.require(actor, session, "partner.create");
          new PartnerDiscount(request.discountPercent());
          if (request.discountPercent().stripTrailingZeros().scale() > 2)
            throw error(Kind.INVALID, "INVALID_DISCOUNT_PRECISION");
          if (!repository.categoryChoosable(request.categoryId())
              || !repository.addressBelongsToCity(request.addressId(), request.cityId()))
            throw error(Kind.INVALID, "INVALID_LOCATION_OR_CATEGORY");
          var store =
              new StoreData(
                  request.storeName().strip(),
                  request.categoryId(),
                  request.cityId(),
                  request.addressId(),
                  optional(request.addressDetails()),
                  optional(request.contactPhone()),
                  null,
                  null,
                  null);
          // The partner's own WhatsApp number: checked before the account exists, so a bad one creates nothing.
          String partnerPhone = PartnerContactPhone.normalize(request.partnerContactPhone());
          UUID account = accounts.createPending(request.userName(), request.phone(), request.pin());
          UUID partner = UUID.randomUUID(), storeId = UUID.randomUUID();
          repository.insertOwner(partner, account, request.discountPercent(), partnerPhone);
          repository.insertStore(storeId, partner, store, "PENDING", clock.instant());
          repository.audit(partner, actor, "PARTNER_CREATED", clock.instant());
          events.publishEvent(new PartnerAwaitingActivation(partner, request.storeName().strip(), actor));
          return new PartnerCreatedResponse(partner, account, storeId, "PENDING");
        });
  }

  public void activate(UUID actor, UUID session, UUID partner) {
    tx.executeWithoutResult(
        s -> {
          access.require(actor, session, "partner.create");
          var owner =
              repository
                  .lockOwner(partner)
                  .orElseThrow(() -> error(Kind.NOT_FOUND, "PARTNER_NOT_FOUND"));
          if ("ACTIVE".equals(owner.status())) return;
          if (!"PENDING".equals(owner.status()))
            throw error(Kind.CONFLICT, "PARTNER_NOT_PENDING");
          // Extra stores added while pending are activated together with the partner.
          if (repository.storeCount(partner) == 0)
            throw error(Kind.CONFLICT, "INITIAL_REGISTRATION_REQUIRED");
          accounts.activate(owner.accountId());
          repository.activateRegistration(partner);
          events.publishEvent(new PartnerListingChanged());
          repository.audit(partner, actor, "PARTNER_ACTIVATED", clock.instant());
        });
  }

  public PartnerContextResponse context(UUID account) {
    var owner =
        repository
            .activeOwner(account, false)
            .orElseThrow(() -> error(Kind.FORBIDDEN, "FORBIDDEN"));
    var today = PartnerTiers.today(clock);
    var tier = owner.tierOn(today);
    return new PartnerContextResponse(
        owner.id(),
        owner.minimum(),
        repository.activeStores(owner.id()),
        tier.name(),
        owner.expiresOn(today),
        tier.pointsPercent());
  }

  public ReferenceDataResponse referenceData() {
    return new ReferenceDataResponse(
        repository.cities(),
        repository.addresses(),
        repository.categories(),
        defaults.current().map(LocationDefaultsView::of).orElse(null));
  }

  public Reference city(UUID actor, UUID session, String name) {
    return tx.execute(
        s -> {
          access.require(actor, session, "partner.create");
          return repository.saveCity(referenceName(name));
        });
  }

  public Address address(UUID actor, UUID session, UUID city, String name) {
    return tx.execute(
        s -> {
          access.require(actor, session, "partner.create");
          if (!repository.lockCity(city)) throw error(Kind.NOT_FOUND, "CITY_NOT_FOUND");
          return repository.saveAddress(city, referenceName(name));
        });
  }

  private static String referenceName(String name) {
    if (name == null) throw error(Kind.INVALID, "INVALID_REFERENCE_NAME");
    String normalized = name.replaceAll("(?U)\\s+", " ").strip();
    if (normalized.isEmpty()
        || normalized.length() > 200
        || normalized.codePoints().anyMatch(Character::isISOControl))
      throw error(Kind.INVALID, "INVALID_REFERENCE_NAME");
    return normalized;
  }

  private static String optional(String value) {
    return value == null || value.isBlank() ? null : value.strip();
  }

  private static DomainException error(Kind status, String code) {
    return new DomainException(status, code);
  }
}
