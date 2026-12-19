package com.jovx.api.rewards.service;

import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.rewards.dto.RewardDtos.*;
import com.jovx.api.rewards.model.RewardModels.*;
import com.jovx.api.rewards.model.RewardRules;
import com.jovx.api.rewards.repository.RewardsRepository;
import com.jovx.api.security.api.AccountDirectory;
import java.util.*;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

/** Turns stored products and reservations into wire views, adding image addresses and the names staff need. */
@Component
@Profile("local-postgres")
class RewardViews {
  private final RewardsRepository repository;
  private final AccountDirectory accounts;
  private final MemberRecords members;
  private final ImageStore images;

  RewardViews(RewardsRepository repository, AccountDirectory accounts, MemberRecords members, ImageStore images) {
    this.repository = repository;
    this.accounts = accounts;
    this.members = members;
    this.images = images;
  }

  String imageUrl(String key) {
    return key == null ? null : images.publicUrl(key);
  }

  PublicRewardProduct publicProduct(Product p) {
    return new PublicRewardProduct(p.id(), p.name(), p.description(), imageUrl(p.imageKey()), p.pointsPrice(),
        p.pickupPlace(), p.pickupMonths());
  }

  AdminRewardProductView adminProduct(Product p) {
    return new AdminRewardProductView(p.id(), p.name(), p.description(), imageUrl(p.imageKey()), p.pointsPrice(),
        p.stock(), p.pickupPlace(), p.pickupMonths(), p.visibility().name(), RewardRules.shown(p), p.createdBy(),
        p.createdAt(), p.updatedAt());
  }

  /** The member's own reservations, with each product's current picture (one lookup for the page). */
  List<RewardReservationView> member(List<Reservation> reservations) {
    var keys = new HashMap<UUID, String>();
    for (var r : reservations)
      keys.computeIfAbsent(r.productId(), id -> repository.product(id).map(Product::imageKey).orElse(null));
    return reservations.stream().map(r -> new RewardReservationView(r.id(), r.status().name(), r.productId(),
        r.productName(), imageUrl(keys.get(r.productId())), r.pointsPaid(), r.pickupPlace(), r.createdAt(),
        r.lastDay(), r.expiresAt(), r.deliveredAt(), r.expiredAt(), r.cancelledAt(), r.cancelReason())).toList();
  }

  RewardReservationView member(Reservation r) {
    return member(List.of(r)).getFirst();
  }

  List<AdminReservationView> admin(List<Reservation> reservations) {
    var people = new HashSet<UUID>();
    var holders = new HashSet<UUID>();
    for (var r : reservations) {
      holders.add(r.memberAccount());
      people.add(r.memberAccount());
      if (r.deliveredBy() != null) people.add(r.deliveredBy());
      if (r.cancelledBy() != null) people.add(r.cancelledBy());
    }
    var names = people.isEmpty() ? Map.<UUID, AccountDirectory.AccountSummary>of() : accounts.summaries(people);
    var numbers = holders.isEmpty() ? Map.<UUID, String>of() : members.memberNumbers(holders);
    return reservations.stream().map(r -> {
      return new AdminReservationView(r.id(), r.status().name(), r.productId(), r.productName(), r.pointsPaid(),
          r.pickupPlace(), r.createdAt(), r.lastDay(), r.expiresAt(), r.memberAccount(), numbers.get(r.memberAccount()),
          name(names, r.memberAccount()), r.deliveredAt(), r.deliveredBy(), name(names, r.deliveredBy()),
          r.deliveryMethod() == null ? null : r.deliveryMethod().name(), r.expiredAt(), r.cancelledAt(),
          r.cancelledBy(), name(names, r.cancelledBy()), r.cancelReason());
    }).toList();
  }

  AdminReservationView admin(Reservation r) {
    return admin(List.of(r)).getFirst();
  }

  /** A deleted account has a placeholder name: report none. */
  private static String name(Map<UUID, AccountDirectory.AccountSummary> names, UUID id) {
    var who = id == null ? null : names.get(id);
    return who == null || "DELETED".equals(who.status()) ? null : who.name();
  }
}
