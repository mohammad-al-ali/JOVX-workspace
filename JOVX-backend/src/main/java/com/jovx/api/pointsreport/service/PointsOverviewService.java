package com.jovx.api.pointsreport.service;

import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.membership.api.MemberStanding;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.points.api.PointsBalances;
import com.jovx.api.pointsreport.dto.PointsOverviewDtos.PointsAmounts;
import com.jovx.api.pointsreport.dto.PointsOverviewDtos.PointsHolder;
import com.jovx.api.pointsreport.dto.PointsOverviewDtos.PointsHolderKind;
import com.jovx.api.pointsreport.dto.PointsOverviewDtos.PointsHolderState;
import com.jovx.api.pointsreport.dto.PointsOverviewDtos.PointsOverview;
import com.jovx.api.rewards.api.ReservedRewardPoints;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AdministrationAccess;
import com.jovx.api.wallets.api.WalletBalances;
import java.time.Clock;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/** Adds up every point the system holds now. Spent, forfeited and expired points are gone and not counted. */
@Service
@Profile("local-postgres")
public class PointsOverviewService {
  static final String PERMISSION = "wallet.manage";

  private final WalletBalances wallets;
  private final PointsBalances points;
  private final ReservedRewardPoints reservations;
  private final PartnerLookup partners;
  private final MemberRecords members;
  private final MemberStanding standing;
  private final AccountDirectory accounts;
  private final AdministrationAccess administration;
  private final TransactionTemplate tx;
  private final Clock clock;

  public PointsOverviewService(WalletBalances wallets, PointsBalances points, ReservedRewardPoints reservations,
      PartnerLookup partners, MemberRecords members, MemberStanding standing, AccountDirectory accounts,
      AdministrationAccess administration, @Qualifier("pointsReportTransactions") TransactionTemplate tx,
      Clock clock) {
    this.wallets = wallets;
    this.points = points;
    this.reservations = reservations;
    this.partners = partners;
    this.members = members;
    this.standing = standing;
    this.accounts = accounts;
    this.administration = administration;
    this.tx = tx;
    this.clock = clock;
  }

  public PointsOverview overview(UUID actor, UUID sid) {
    return tx.execute(s -> {
      administration.require(actor, sid, PERMISSION);
      var holders = new ArrayList<PointsHolder>(partnerHolders());
      holders.addAll(memberHolders());
      holders.sort(Comparator.comparingLong((PointsHolder h) -> h.points().total()).reversed()
          .thenComparing(PointsHolder::name));
      return new PointsOverview(sum(holders, null), sum(holders, PointsHolderKind.PARTNER),
          sum(holders, PointsHolderKind.MEMBER), List.copyOf(holders));
    });
  }

  private List<PointsHolder> partnerHolders() {
    var balances = wallets.all().stream().filter(w -> w.balance() > 0 || w.held() > 0).toList();
    var refs = partners.byIds(balances.stream().map(WalletBalances.Balance::partnerId).toList());
    return balances.stream().map(w -> {
      PartnerRef partner = refs.get(w.partnerId());
      boolean usable = partner != null && partner.active();
      return new PointsHolder(PointsHolderKind.PARTNER, w.partnerId(), partner == null ? "" : partner.name(), null,
          usable ? PointsHolderState.ACTIVE : PointsHolderState.PARTNER_STOPPED,
          PointsAmounts.of(usable ? w.balance() : 0, w.held() + (usable ? 0 : w.balance())));
    }).toList();
  }

  private List<PointsHolder> memberHolders() {
    var balances = points.positive();
    var reserved = reservations.byMember();
    var ids = new HashSet<UUID>(balances.keySet());
    ids.addAll(reserved.keySet());
    var usable = members.currentCardHolders(clock.instant());
    var numbers = members.memberNumbers(ids);
    var names = accounts.summaries(ids);
    return ids.stream().map(id -> {
      PointsHolderState state = usable.contains(id) ? PointsHolderState.ACTIVE
          : standing.termActive(id) ? PointsHolderState.MEMBER_STOPPED : PointsHolderState.MEMBERSHIP_ENDED;
      long balance = balances.getOrDefault(id, 0L);
      var account = names.get(id);
      return new PointsHolder(PointsHolderKind.MEMBER, id, account == null ? "" : account.name(), numbers.get(id), state,
          PointsAmounts.of(state == PointsHolderState.ACTIVE ? balance : 0,
              reserved.getOrDefault(id, 0L) + (state == PointsHolderState.ACTIVE ? 0 : balance)));
    }).toList();
  }

  /** The sum over the holders of one kind, or over all when kind is null. */
  private static PointsAmounts sum(List<PointsHolder> holders, PointsHolderKind kind) {
    var of = holders.stream().filter(h -> kind == null || h.kind() == kind).map(PointsHolder::points).toList();
    return PointsAmounts.of(of.stream().mapToLong(PointsAmounts::active).sum(),
        of.stream().mapToLong(PointsAmounts::frozen).sum());
  }
}
