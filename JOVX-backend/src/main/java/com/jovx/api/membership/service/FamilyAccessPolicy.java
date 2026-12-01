package com.jovx.api.membership.service;

import com.jovx.api.membership.api.Households;
import com.jovx.api.membership.model.MembershipModels.FamilyAccount;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.AccountRoleConstraint;
import com.jovx.api.security.api.LoginEligibility;
import java.util.Optional;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

/**
 * A family account signs in while it has not been removed and its holder's membership exists; like the
 * holder, it still signs in after the term has ended (decision 55).
 */
@Service
@Profile("local-postgres")
public class FamilyAccessPolicy implements LoginEligibility, AccountRoleConstraint, Households {
  static final String ROLE = "FAMILY_MEMBER";
  private final MembershipRepository repository;
  private final FamilyAccountRepository families;

  public FamilyAccessPolicy(MembershipRepository repository, FamilyAccountRepository families) {
    this.repository = repository; this.families = families;
  }

  public boolean supports(String role) {
    return ROLE.equals(role);
  }

  public boolean allowed(UUID account, String role) {
    return supports(role) && families.currentHolder(account).isPresent();
  }

  /** A family record, removed or not, ties the account to its role. */
  public boolean permits(UUID account, String role) {
    return ROLE.equals(role) || families.find(account).isEmpty();
  }

  public Optional<Household> of(UUID account) {
    Optional<UUID> holder = repository.isMember(account) ? Optional.of(account) : families.currentHolder(account);
    return holder.map(h -> new Household(h, families.current(h).stream().map(FamilyAccount::accountId).toList()));
  }
}
