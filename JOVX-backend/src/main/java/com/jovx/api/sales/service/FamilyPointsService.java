package com.jovx.api.sales.service;

import com.jovx.api.membership.api.FamilyPoints;
import com.jovx.api.sales.repository.SalesRepository;
import java.util.Collection;
import java.util.Map;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

/** The points a holder's family accounts earned for the holder: one grouped read over the completed sales. */
@Service
@Profile("local-postgres")
public class FamilyPointsService implements FamilyPoints {
  private final SalesRepository repository;

  public FamilyPointsService(SalesRepository repository) {
    this.repository = repository;
  }

  @Override
  public Map<UUID, Long> earnedFor(UUID holder, Collection<UUID> familyAccounts) {
    return familyAccounts.isEmpty() ? Map.of() : repository.pointsByBuyer(holder, familyAccounts);
  }
}
