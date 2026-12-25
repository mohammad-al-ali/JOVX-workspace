package com.jovx.api.points.service;

import com.jovx.api.points.api.PointsBalances;
import com.jovx.api.points.repository.PointsRepository;
import java.util.Map;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

@Service
@Profile("local-postgres")
public class PointsBalancesService implements PointsBalances {
  private final PointsRepository repository;

  public PointsBalancesService(PointsRepository repository) {
    this.repository = repository;
  }

  @Override
  public Map<UUID, Long> positive() {
    return repository.positiveBalances();
  }
}
