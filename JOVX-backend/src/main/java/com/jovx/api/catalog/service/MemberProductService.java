package com.jovx.api.catalog.service;

import com.jovx.api.catalog.dto.CatalogDtos.PartnerSectionPage;
import com.jovx.api.catalog.dto.CatalogDtos.PublicProductPage;
import com.jovx.api.catalog.model.CatalogModels.Rules;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.security.api.ActorAccess;
import java.time.Clock;
import java.util.Set;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * What a signed-in MEMBER or FAMILY_MEMBER account does with the Store's products: marking favourites and
 * reading the list with them. Each account has its own favourites, a family account included (as with partner
 * ratings, owner decision 2026-12-04).
 */
@Service
@Profile("local-postgres")
public class MemberProductService {
  static final Set<String> SHOPPERS = Set.of("MEMBER", "FAMILY_MEMBER");

  private final CatalogService catalog;
  private final CatalogRepository repository;
  private final PartnerLookup partners;
  private final ActorAccess actors;
  private final TransactionTemplate tx;
  private final Clock clock;

  public MemberProductService(CatalogService catalog, CatalogRepository repository, PartnerLookup partners,
      ActorAccess actors, @Qualifier("catalogTransactions") TransactionTemplate tx, Clock clock) {
    this.catalog = catalog; this.repository = repository; this.partners = partners; this.actors = actors;
    this.tx = tx; this.clock = clock;
  }

  /**
   * The public search for the signed-in account: the same filters, orders and paging, each item telling whether
   * the account marked it, and favouritesOnly narrowing the list to the marked ones.
   */
  public PublicProductPage search(UUID actor, UUID sid, String role, Boolean favouritesOnly, String text,
      UUID categoryId, UUID cityId, UUID storeId, Long minPrice, Long maxPrice, Boolean inStockOnly, String sort,
      String seed, Integer offset, Integer limit) {
    // The account row is locked only for the check, not while the list is read.
    tx.executeWithoutResult(s -> requireShopper(actor, sid, role));
    return catalog.search(actor, Boolean.TRUE.equals(favouritesOnly), text, categoryId, cityId, storeId, minPrice,
        maxPrice, inStockOnly, sort, seed, offset, limit);
  }

  /**
   * The category sections for the signed-in account: the same sections as the public route, each product telling
   * whether the account marked it.
   */
  public PartnerSectionPage productsByPartner(UUID actor, UUID sid, String role, UUID categoryId, UUID cityId,
      Integer offset, Integer limit) {
    tx.executeWithoutResult(s -> requireShopper(actor, sid, role));
    return catalog.productsByPartner(actor, categoryId, cityId, offset, limit);
  }

  /**
   * Marks a product members can see now: approved, shown by its partner, in an active store of an active partner.
   * Any other product, like an unknown id, is PRODUCT_NOT_FOUND. Marking a favourite again changes nothing.
   */
  public void add(UUID actor, UUID sid, String role, UUID productId) {
    tx.executeWithoutResult(s -> {
      requireShopper(actor, sid, role);
      var product = repository.product(productId).orElseThrow(MemberProductService::notFound);
      // Listed: an active store of an active partner.
      boolean listed = partners.listedStores().stream().anyMatch(store -> store.id().equals(product.storeId()));
      if (!listed || !Rules.visibleToMembers(product, true, true)) throw notFound();
      repository.addFavourite(actor, productId, clock.instant());
    });
  }

  /**
   * Afterwards the product is not a favourite of the account, whatever it was: not marked, hidden since, or an
   * unknown id. So a member can always drop a favourite, and a retry is safe.
   */
  public void remove(UUID actor, UUID sid, String role, UUID productId) {
    tx.executeWithoutResult(s -> {
      requireShopper(actor, sid, role);
      repository.removeFavourite(actor, productId);
    });
  }

  /** The role comes from the token and is re-checked against the stored account and its session. */
  private void requireShopper(UUID actor, UUID sid, String role) {
    if (role == null || !SHOPPERS.contains(role)) throw new DomainException(Kind.FORBIDDEN, "FORBIDDEN");
    actors.requireRole(actor, sid, role);
  }

  private static DomainException notFound() {
    return new DomainException(Kind.NOT_FOUND, "PRODUCT_NOT_FOUND");
  }
}
