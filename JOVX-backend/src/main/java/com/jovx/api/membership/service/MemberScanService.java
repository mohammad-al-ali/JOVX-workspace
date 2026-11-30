package com.jovx.api.membership.service;

import com.jovx.api.membership.api.MemberScans;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import java.time.Clock;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

/** Resolves a scanned QR or printed card for the point of sale, inside the caller's transaction. */
@Service
@Profile("local-postgres")
public class MemberScanService implements MemberScans {
  private final MembershipRepository repository;
  private final FamilyAccountRepository families;
  private final OfflineCodeService offline;
  private final Clock clock;

  public MemberScanService(
      MembershipRepository repository, FamilyAccountRepository families, OfflineCodeService offline, Clock clock) {
    this.repository = repository; this.families = families; this.offline = offline; this.clock = clock;
  }

  public Optional<ScannedMember> consumeQr(String token, Instant now) {
    if (token != null && token.startsWith(OFFLINE_PREFIX)) {
      // The card the phone was enrolled with must still be the holder's: a replaced card ends the phone too.
      return offline.consume(token, now).flatMap(ids -> repository.card(ids[1])
          .filter(card -> ids[0].equals(card.member())).flatMap(this::scanned).map(m -> m.presentedBy(ids[2])));
    }
    if (token == null || !token.startsWith(QR_PREFIX) || token.length() > 100) return Optional.empty();
    String digest = MemberSelfService.digest(token);
    // The member is held before the token row is locked: a deletion takes them in that order too.
    repository.scanTokenMember(digest).ifPresent(repository::holdMember);
    return repository.consumeScanToken(digest, now).flatMap(ids -> {
      UUID shownBy = ids[2];
      // A family account removed after its code was issued buys nothing.
      if (shownBy != null && !families.currentHolder(shownBy).filter(ids[0]::equals).isPresent())
        return Optional.empty();
      return repository.card(ids[1]).flatMap(this::scanned).map(m -> m.presentedBy(shownBy));
    });
  }

  public boolean holdPresenter(UUID familyAccount, UUID holder) {
    return families.holdCurrent(familyAccount, holder);
  }

  public Optional<ScannedMember> byCard(String cardCode) {
    String code = Terms.cardCode(cardCode);
    return code == null ? Optional.empty() : repository.cardByCode(code).flatMap(this::scanned);
  }

  public Optional<ScannedMember> byCardId(UUID cardId) {
    return repository.card(cardId).flatMap(this::scanned);
  }

  public Optional<ScannedMember> holdForSale(UUID cardId) {
    return repository.card(cardId).filter(c -> c.member() != null).flatMap(c -> {
      repository.holdMember(c.member());
      // Read again: a deletion that held the member first has committed by now.
      return byCardId(cardId);
    });
  }

  private Optional<ScannedMember> scanned(Card card) {
    if (card.member() == null) return Optional.empty();
    return repository.member(card.member()).map(m -> new ScannedMember(
        m.accountId(), card.id(), m.memberNumber(), Terms.maskedCode(card.code()),
        Terms.state(clock.instant(), m.expiresAt()) == MembershipState.ACTIVE,
        card.status() == CardStatus.ASSIGNED));
  }
}
