package com.jovx.api.memberlocation.service;

import com.jovx.api.memberlocation.api.LocationErasure;
import com.jovx.api.memberlocation.repository.MemberLocationRepository;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronizationManager;

@Service
@Profile("local-postgres")
public class LocationErasureService implements LocationErasure {
  private final MemberLocationRepository repository;

  public LocationErasureService(MemberLocationRepository repository) {
    this.repository = repository;
  }

  public void eraseMember(UUID memberAccount) {
    if (!TransactionSynchronizationManager.isActualTransactionActive())
      throw new IllegalStateException("Location erasure must join the caller's transaction");
    repository.delete(memberAccount);
  }
}
