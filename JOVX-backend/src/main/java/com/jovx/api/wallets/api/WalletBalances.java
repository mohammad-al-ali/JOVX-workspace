package com.jovx.api.wallets.api;

import java.util.List;
import java.util.UUID;

/** Every partner wallet's points, for reporting. Authorization belongs to the caller. */
public interface WalletBalances {
  List<Balance> all();

  /** balance: spendable points. held: points waiting for a refund decision. */
  record Balance(UUID partnerId, long balance, long held) {}
}
