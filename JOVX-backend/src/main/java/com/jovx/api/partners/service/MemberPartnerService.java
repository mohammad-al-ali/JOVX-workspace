package com.jovx.api.partners.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.partners.dto.PartnerDtos.PartnerFavouriteIds;
import com.jovx.api.partners.dto.PartnerDtos.PublicStorePage;
import com.jovx.api.partners.repository.PartnerFavouriteRepository;
import com.jovx.api.security.api.ActorAccess;
import java.time.Clock;
import java.util.Comparator;
import java.util.Set;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * What a signed-in MEMBER or FAMILY_MEMBER account does with the partners: marking favourites and reading the stores
 * list with them. Each account has its own favourites, a family account included, and a favourite is on the partner
 * as a whole, so every store of it counts (owner decisions 2026-12-14; as with product favourites and partner ratings).
 */
@Service
@Profile("local-postgres")
public class MemberPartnerService {
  static final Set<String> SHOPPERS = Set.of("MEMBER", "FAMILY_MEMBER");

  private final PartnerDirectoryService directory;
  private final PartnerFavouriteRepository repository;
  private final ActorAccess actors;
  private final TransactionTemplate tx;
  private final Clock clock;

  public MemberPartnerService(PartnerDirectoryService directory, PartnerFavouriteRepository repository,
      ActorAccess actors, @Qualifier("partnerTransactions") TransactionTemplate tx, Clock clock) {
    this.directory = directory; this.repository = repository; this.actors = actors; this.tx = tx; this.clock = clock;
  }

  /**
   * The public stores list for the signed-in account: the same filters, orders and paging, each item telling whether
   * the account marked its partner, and favouritesOnly narrowing the list to the stores of the marked partners.
   */
  public PublicStorePage stores(UUID actor, UUID sid, String role, Boolean favouritesOnly, String text, UUID cityId,
      UUID categoryId, String tier, String sort, Double lat, Double lng, Integer offset, Integer limit, String openNow) {
    return stores(actor, sid, role, favouritesOnly, text, cityId, categoryId, tier, sort, lat, lng, offset, limit,
        openNow, null);
  }

  /** As above, with the seed of the RANDOM sort (see {@link PartnerDirectoryService#stores}). */
  public PublicStorePage stores(UUID actor, UUID sid, String role, Boolean favouritesOnly, String text, UUID cityId,
      UUID categoryId, String tier, String sort, Double lat, Double lng, Integer offset, Integer limit, String openNow,
      String seed) {
    // The account row is locked only for the check, not while the list is read.
    tx.executeWithoutResult(s -> requireShopper(actor, sid, role));
    return directory.memberStores(repository.partnersOf(actor), Boolean.TRUE.equals(favouritesOnly), text, cityId,
        categoryId, tier, sort, lat, lng, offset, limit, openNow, seed);
  }

  /**
   * Every partner the account marked, whatever its status (the set the stores list uses for its favourite flags),
   * ordered by the id as text so the answer is stable. Empty when the account marked none.
   */
  public PartnerFavouriteIds favouriteIds(UUID actor, UUID sid, String role) {
    tx.executeWithoutResult(s -> requireShopper(actor, sid, role));
    return new PartnerFavouriteIds(repository.partnersOf(actor).stream()
        .sorted(Comparator.comparing(UUID::toString)).toList());
  }

  /**
   * Marks a partner members can see: active, with at least one active store. Any other partner, like an unknown id,
   * is PARTNER_NOT_FOUND. Marking a favourite again changes nothing.
   */
  public void add(UUID actor, UUID sid, String role, UUID partnerId) {
    tx.executeWithoutResult(s -> {
      requireShopper(actor, sid, role);
      if (!repository.listed(partnerId)) throw new DomainException(Kind.NOT_FOUND, "PARTNER_NOT_FOUND");
      repository.add(actor, partnerId, clock.instant());
    });
  }

  /**
   * Afterwards the partner is not a favourite of the account, whatever it was: not marked, suspended or terminated
   * since, or an unknown id. So a member can always drop a favourite, and a retry is safe.
   */
  public void remove(UUID actor, UUID sid, String role, UUID partnerId) {
    tx.executeWithoutResult(s -> {
      requireShopper(actor, sid, role);
      repository.remove(actor, partnerId);
    });
  }

  /** The role comes from the token and is re-checked against the stored account and its session. */
  private void requireShopper(UUID actor, UUID sid, String role) {
    if (role == null || !SHOPPERS.contains(role)) throw new DomainException(Kind.FORBIDDEN, "FORBIDDEN");
    actors.requireRole(actor, sid, role);
  }
}
