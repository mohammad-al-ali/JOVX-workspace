package com.jovx.api.partners.service;

import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.repository.PartnerLookupRepository;
import com.jovx.api.partners.repository.PartnerRepository;
import com.jovx.api.partners.model.PartnerTiers;
import java.time.Clock;
import java.time.LocalDate;
import java.util.*;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

/** partners::api implementation; the SQL lives in {@link PartnerLookupRepository}. */
@Service
@Profile("local-postgres")
public class PartnerLookupService implements PartnerLookup {
  private final PartnerLookupRepository repository;
  private final PartnerRepository directory;
  private final Clock clock;

  public PartnerLookupService(PartnerLookupRepository repository, PartnerRepository directory, Clock clock) {
    this.repository = repository;
    this.directory = directory;
    this.clock = clock;
  }

  /** The expiry of a tier is judged against this date: Damascus today, from the injected clock. */
  private LocalDate today() {
    return PartnerTiers.today(clock);
  }

  public Optional<PartnerRef> ownedBy(UUID account) {
    return repository.ownedBy(account, today());
  }

  public Optional<PartnerRef> employerOf(UUID employee) {
    return repository.employerOf(employee, today());
  }

  public Optional<PartnerRef> byId(UUID partner) {
    return repository.byId(partner, today());
  }

  public Map<UUID, PartnerRef> byIds(Collection<UUID> partners) {
    return partners.isEmpty() ? Map.of() : repository.byIds(partners, today());
  }

  public List<PartnerRef> all() {
    return repository.all(today());
  }

  public Optional<StoreRef> store(UUID store) {
    return repository.store(store);
  }

  public List<StoreRef> stores(UUID partner) {
    return repository.stores(partner);
  }

  public Set<UUID> partnersNamed(String text) {
    return text == null || text.isBlank() ? Set.of() : repository.partnersNamed(text);
  }

  public Optional<UUID> ownerAccount(UUID partnerId) {
    return repository.ownerAccount(partnerId);
  }

  public List<ListedStore> listedStores() {
    return repository.listedStores(today());
  }

  public Set<UUID> employeeStores(UUID employee) {
    return repository.employeeStores(employee);
  }

  /** The same rows, day and rules as the public stores list and the Home section, so the three always agree. */
  public List<RankedPartner> dailyOrder(UUID cityId) {
    var today = today();
    var rows = PartnerDirectoryService.rows(directory.directoryRows(null, cityId, null, Set.of()), today);
    return PartnerTiers.dailyPartners(rows, today.toEpochDay());
  }
}
