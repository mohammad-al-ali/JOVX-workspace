package com.jovx.api.membership.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.dto.MembershipDtos.*;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.CardSignIn;
import com.jovx.api.security.api.LoginResult;
import com.jovx.api.security.api.MemberAccounts;
import java.util.Optional;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

/**
 * Sign-in with the scanned printed card (owner decision 2026-12-14): the card is resolved here, the sign-in
 * itself is the security module's. Only the member the card is assigned to signs in with it; a family
 * account has no card.
 *
 * <p>Known gap: the card is read before the sign-in transaction, so a card suspended in between can still sign
 * in once. Harmless: the account's own status is re-checked under its row lock, and the member can sign in by
 * phone anyway.
 *
 * <p>Deliberately no transaction: both reads are single statements, and the sign-in runs its own transaction
 * so that a wrong PIN stays counted although the request fails.
 */
@Service
@Profile("local-postgres")
public class MemberCardSignInService {
  private final MembershipRepository repository;
  private final MemberAccounts accounts;
  private final AccountDirectory directory;
  private final CardSignIn signIn;

  public MemberCardSignInService(
      MembershipRepository repository, MemberAccounts accounts, AccountDirectory directory, CardSignIn signIn) {
    this.repository = repository; this.accounts = accounts; this.directory = directory; this.signIn = signIn;
  }

  /** Read-only. Order: not recognised, suspended, never activated (NEW), otherwise ACTIVATED. */
  public CardStateView state(CardStateRequest r) {
    var card = recognised(r.cardCode());
    if (card.isEmpty()) return new CardStateView(CardSignInState.UNKNOWN);
    if (card.get().status() == CardStatus.SUSPENDED) return new CardStateView(CardSignInState.SUSPENDED);
    return new CardStateView(accounts.unclaimed(card.get().member()) ? CardSignInState.NEW : CardSignInState.ACTIVATED);
  }

  /**
   * Same session as the phone sign-in. A suspended card is refused before any PIN check, so it counts no
   * attempt. A card that is not recognised, has no member or whose account was never activated fails like an
   * unknown phone, at the same cost.
   */
  public LoginResult login(CardLoginRequest r) {
    var card = recognised(r.cardCode());
    if (card.isEmpty()) return signIn.rejectUnknownCard(r.pin());
    if (card.get().status() == CardStatus.SUSPENDED) throw new DomainException(Kind.CONFLICT, "CARD_SUSPENDED");
    UUID member = card.get().member();
    if (accounts.unclaimed(member)) return signIn.rejectUnknownCard(r.pin());
    return signIn.signInWithCard(member, r.pin());
  }

  /**
   * The card, only when it can be spoken of: a well-formed code, in the table, assigned to a member whose
   * account is not deleted. Everything else is one answer, so none of the three can be probed.
   * A deleted account's card is suspended by the erasure; it is reported as not recognised (open question
   * to the owner), not as suspended.
   */
  private Optional<Card> recognised(String typed) {
    String code = Terms.cardCode(typed);
    if (code == null) return Optional.empty();
    return repository.cardByCode(code).filter(c -> c.member() != null && !deleted(c.member()));
  }

  private boolean deleted(UUID member) {
    var who = directory.summaries(java.util.List.of(member)).get(member);
    return who == null || "DELETED".equals(who.status());
  }
}
