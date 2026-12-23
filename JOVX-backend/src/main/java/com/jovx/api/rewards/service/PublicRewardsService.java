package com.jovx.api.rewards.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.rewards.dto.RewardDtos.*;
import com.jovx.api.rewards.model.RewardRules;
import com.jovx.api.rewards.repository.RewardsRepository;
import java.util.Optional;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

/**
 * What guests, members and family members see of the points store: published products with at least one piece left.
 * A hidden product or one with no stock is not in the list and its page answers not found. Public: no account.
 */
@Service
@Profile("local-postgres")
public class PublicRewardsService {
  static final int MAX_OFFSET = 10_000, MAX_LIMIT = 100, DEFAULT_LIMIT = 20;
  private final RewardsRepository repository;
  private final RewardViews views;
  private final ImageStore images;

  PublicRewardsService(RewardsRepository repository, RewardViews views, ImageStore images) {
    this.repository = repository;
    this.views = views;
    this.images = images;
  }

  /** Newest first. */
  public PublicRewardPage products(Integer offset, Integer limit) {
    int from = offset == null ? 0 : offset, size = limit == null ? DEFAULT_LIMIT : limit;
    if (from < 0 || from > MAX_OFFSET || size < 1 || size > MAX_LIMIT) throw new DomainException(Kind.INVALID, "INVALID_QUERY");
    var page = repository.publicPage(from, size);
    return new PublicRewardPage(page.items().stream().map(views::publicProduct).toList(), page.total(), from, size);
  }

  public PublicRewardProduct product(java.util.UUID id) {
    return repository.product(id).filter(RewardRules::shown).map(views::publicProduct)
        .orElseThrow(() -> new DomainException(Kind.NOT_FOUND, "REWARD_PRODUCT_NOT_FOUND"));
  }

  /** Development storage only; empty for any key the local store does not hold. */
  public Optional<byte[]> localImage(String key) {
    return images.read(key);
  }
}
