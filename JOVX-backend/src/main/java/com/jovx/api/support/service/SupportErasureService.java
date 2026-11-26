package com.jovx.api.support.service;

import com.jovx.api.support.api.SupportErasure;
import com.jovx.api.support.repository.SupportRepository;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronizationManager;

/**
 * Tickets are deleted rather than blanked: they hold nothing the platform has to keep, and every part of
 * them is the member's conversation.
 */
@Service
@Profile("local-postgres")
public class SupportErasureService implements SupportErasure {
  private final SupportRepository repository;

  public SupportErasureService(SupportRepository repository) {
    this.repository = repository;
  }

  public void eraseMember(UUID memberAccount) {
    if (!TransactionSynchronizationManager.isActualTransactionActive())
      throw new IllegalStateException("Support erasure must join the caller's transaction");
    repository.eraseMember(memberAccount);
  }
}
