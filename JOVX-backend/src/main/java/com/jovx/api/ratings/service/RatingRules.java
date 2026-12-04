package com.jovx.api.ratings.service;

import static com.jovx.api.ratings.model.RatingModels.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.ratings.dto.RatingDtos.*;
import com.jovx.api.ratings.model.RatingModels.Listed;
import com.jovx.api.ratings.model.RatingModels.Summary;
import com.jovx.api.security.api.AccountDirectory;
import java.time.Clock;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.*;
import java.util.stream.IntStream;

/** What the member's, the public's, the partner's and administration's sides share. */
final class RatingRules {
  private RatingRules() {}

  /** A page request inside the bounds of the public stores list. */
  record Page(int offset, int limit) {}

  /** offset 0 to 10000 (default 0), limit 1 to 50 (default 20); otherwise INVALID_QUERY. */
  static Page page(Integer offset, Integer limit) {
    int from = offset == null ? 0 : offset, size = limit == null ? DEFAULT_LIMIT : limit;
    if (from < 0 || from > MAX_OFFSET || size < 1 || size > MAX_LIMIT) throw error(Kind.INVALID, "INVALID_QUERY");
    return new Page(from, size);
  }

  /** The summary and one page of visible ratings, each with the rater's name read live. */
  static PartnerRatingPage view(UUID partner, Summary summary, List<Listed> rows, Page page,
      AccountDirectory directory) {
    var names = names(rows.stream().map(r -> r.rating().account()).distinct().toList(), directory);
    var items = rows.stream().map(r -> new PublicRatingItem(names.getOrDefault(r.rating().account(), ""),
        r.rating().stars(), r.reasonLabel(), r.rating().updatedAt())).toList();
    var distribution = IntStream.rangeClosed(MIN_STARS, MAX_STARS).mapToObj(s -> new StarCount(s, summary.of(s)))
        .toList();
    return new PartnerRatingPage(partner, summary.average(), summary.count(), distribution, page.offset(),
        page.limit(), items);
  }

  /** Names of accounts that still exist; a deleted account has no entry. */
  static Map<UUID, String> names(Collection<UUID> accounts, AccountDirectory directory) {
    if (accounts.isEmpty()) return Map.of();
    var result = new HashMap<UUID, String>();
    directory.summaries(accounts).forEach((id, summary) -> {
      if (!"DELETED".equals(summary.status()) && summary.name() != null) result.put(id, summary.name());
    });
    return result;
  }

  static Instant now(Clock clock) {
    return clock.instant().truncatedTo(ChronoUnit.MICROS);
  }

  static DomainException partnerNotFound() {
    return error(Kind.NOT_FOUND, "PARTNER_NOT_FOUND");
  }

  static DomainException ratingNotFound() {
    return error(Kind.NOT_FOUND, "RATING_NOT_FOUND");
  }

  static DomainException error(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
