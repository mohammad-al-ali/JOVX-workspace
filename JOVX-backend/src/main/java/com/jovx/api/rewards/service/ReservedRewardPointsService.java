package com.jovx.api.rewards.service;

import com.jovx.api.rewards.api.ReservedRewardPoints;
import com.jovx.api.rewards.repository.RewardsRepository;
import java.util.Map;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

@Service
@Profile("local-postgres")
public class ReservedRewardPointsService implements ReservedRewardPoints {
  private final RewardsRepository repository;

  public ReservedRewardPointsService(RewardsRepository repository) {
    this.repository = repository;
  }

  @Override
  public Map<UUID, Long> byMember() {
    return repository.readyPointsByMember();
  }
}
