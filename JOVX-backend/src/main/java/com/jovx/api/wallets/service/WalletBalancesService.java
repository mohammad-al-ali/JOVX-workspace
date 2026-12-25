package com.jovx.api.wallets.service;

import com.jovx.api.wallets.api.WalletBalances;
import com.jovx.api.wallets.repository.WalletRepository;
import java.util.List;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

@Service
@Profile("local-postgres")
public class WalletBalancesService implements WalletBalances {
  private final WalletRepository repository;

  public WalletBalancesService(WalletRepository repository) {
    this.repository = repository;
  }

  @Override
  public List<Balance> all() {
    return repository.wallets().values().stream().map(w -> new Balance(w.partnerId(), w.balance(), w.held())).toList();
  }
}
