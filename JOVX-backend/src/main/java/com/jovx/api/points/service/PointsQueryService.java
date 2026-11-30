package com.jovx.api.points.service;

import com.jovx.api.membership.api.Households;
import com.jovx.api.membership.api.MemberStanding;
import com.jovx.api.points.dto.PointsDtos.Balance;
import com.jovx.api.points.dto.PointsDtos.HistoryEntry;
import com.jovx.api.points.repository.PointsRepository;
import java.util.*;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

@Service
@Profile("local-postgres")
public class PointsQueryService {
  private final PointsRepository repository;
  private final MemberStanding standing;
  private final Households households;

  public PointsQueryService(PointsRepository repository, MemberStanding standing, Households households) {
    this.repository = repository; this.standing = standing; this.households = households;
  }

  /**
   * The balance is shown in full; it is frozen (not spendable) after the term ends (decision 55). Points
   * belong to the card holder alone: a family account reads the holder's balance and nothing else (owner
   * decision 2026-11-29).
   */
  public Balance balance(UUID account) {
    UUID holder = households.of(account).map(Households.Household::holder).orElse(account);
    return new Balance(repository.balance(holder), !standing.termActive(holder));
  }

  public List<HistoryEntry> history(UUID member, int offset, int limit) {
    return repository.history(member, offset, limit).stream()
        .map(e -> new HistoryEntry(e.id(), e.delta(), e.balanceAfter(), e.kind(), e.referenceId(), e.createdAt()))
        .toList();
  }
}
