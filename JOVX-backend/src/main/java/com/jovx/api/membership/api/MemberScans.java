package com.jovx.api.membership.api;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

/**
 * Identifies the member a partner scanned (decisions 16, 17). The caller owns the transaction.
 * A QR token works once and only for 60 seconds; a code the phone made offline works once and only around
 * its time step; a physical card works without a scan limit.
 */
public interface MemberScans {
  /** Prefix of the member app's QR text; anything else is read as a printed card code. */
  String QR_PREFIX = "JX2.";

  /** Prefix of a code the member's phone made by itself, without a connection. */
  String OFFLINE_PREFIX = "JX3.";

  /**
   * Uses up the QR token or the offline code, holding its member as {@link #holdForSale} does. Empty when
   * unknown, already used or expired, and when the family account it belongs to has been removed since. An
   * offline code is also empty once its phone was replaced, signed out or has not reported for too long.
   */
  Optional<ScannedMember> consumeQr(String token, Instant now);

  /** The member a printed card is assigned to. Empty when the card is unknown or unsold. */
  Optional<ScannedMember> byCard(String cardCode);

  /** The member that a card belongs to, for receipts. Empty once the member's account is deleted. */
  Optional<ScannedMember> byCardId(UUID cardId);

  /**
   * Like {@link #byCardId}, and keeps that member from being deleted until the caller's transaction
   * ends. Use it, before writing anything for the member, whenever the answer permits a write.
   */
  Optional<ScannedMember> holdForSale(UUID cardId);

  /**
   * True while the family account still belongs to the holder's household; its removal then waits until the
   * caller's transaction ends. Call it before a sale is stored for a scan that names a family account.
   */
  boolean holdPresenter(UUID familyAccount, UUID holder);

  /**
   * termActive: membership not ended. cardActive: the card is assigned, not suspended.
   * A sale needs both (decisions 50, 55). memberAccount is always the card holder; presentedBy is the family
   * account whose QR code was scanned, or null for the holder's own QR code and for the printed card.
   */
  record ScannedMember(
      UUID memberAccount, UUID cardId, String memberNumber, String maskedCard, boolean termActive, boolean cardActive,
      UUID presentedBy) {
    public ScannedMember(
        UUID memberAccount, UUID cardId, String memberNumber, String maskedCard, boolean termActive,
        boolean cardActive) {
      this(memberAccount, cardId, memberNumber, maskedCard, termActive, cardActive, null);
    }

    public ScannedMember presentedBy(UUID familyAccount) {
      return new ScannedMember(memberAccount, cardId, memberNumber, maskedCard, termActive, cardActive, familyAccount);
    }

    public boolean canTransact() {
      return termActive && cardActive;
    }
  }
}
