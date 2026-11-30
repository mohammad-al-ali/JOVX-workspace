package com.jovx.api.membership.api;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

/**
 * Identifies the member a partner scanned (decisions 16, 17). The caller owns the transaction.
 * A QR token works once and only for 60 seconds; a physical card works without a scan limit.
 */
public interface MemberScans {
  /** Prefix of the member app's QR text; anything else is read as a printed card code. */
  String QR_PREFIX = "JX2.";

  /**
   * Uses up the QR token, holding its member as {@link #holdForSale} does. Empty when unknown, already used
   * or expired, and when the family account it was issued to has been removed since.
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
