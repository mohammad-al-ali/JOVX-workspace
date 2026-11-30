package com.jovx.api.membership.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/** What the point of sale learns from a scanned QR code about who shows it. */
class FamilyQrScanTest {
  private static final Instant NOW = Instant.parse("2026-11-30T09:00:00Z");
  private final MembershipRepository repository = mock(MembershipRepository.class);
  private final FamilyAccountRepository families = mock(FamilyAccountRepository.class);
  private final MemberScanService scans = new MemberScanService(repository, families, mock(OfflineCodeService.class), Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID holder = UUID.randomUUID();
  private final UUID sara = UUID.randomUUID();
  private final Card card =
      new Card(UUID.randomUUID(), "CODE-1234", "batch", CardStatus.ASSIGNED, holder, NOW, NOW, null);

  @BeforeEach
  void theHoldersCard() {
    when(repository.card(card.id())).thenReturn(Optional.of(card));
    when(repository.member(holder)).thenReturn(Optional.of(
        new Member(holder, "JVX-000001", UUID.randomUUID(), NOW.minusSeconds(3600), NOW.plusSeconds(3600))));
  }

  private void aToken(UUID shownBy) {
    when(repository.consumeScanToken(anyString(), eq(NOW)))
        .thenReturn(Optional.of(new UUID[] {holder, card.id(), shownBy}));
  }

  @Test
  void aFamilyCodeIsTheHoldersCardPresentedByTheFamilyAccount() {
    aToken(sara);
    when(families.currentHolder(sara)).thenReturn(Optional.of(holder));

    var scanned = scans.consumeQr("JX2.token", NOW).orElseThrow();

    assertEquals(holder, scanned.memberAccount());
    assertEquals(card.id(), scanned.cardId());
    assertEquals(sara, scanned.presentedBy());
    assertTrue(scanned.canTransact());
  }

  @Test
  void theHoldersCodeAndThePrintedCardArePresentedByNobodyElse() {
    aToken(null);
    assertNull(scans.consumeQr("JX2.token", NOW).orElseThrow().presentedBy());
    assertNull(scans.byCardId(card.id()).orElseThrow().presentedBy());
    verifyNoInteractions(families);
  }

  @Test
  void aFamilyAccountRemovedAfterItsCodeWasIssuedBuysNothing() {
    aToken(sara);
    assertTrue(scans.consumeQr("JX2.token", NOW).isEmpty(), "removed");

    when(families.currentHolder(sara)).thenReturn(Optional.of(UUID.randomUUID()));
    assertTrue(scans.consumeQr("JX2.token", NOW).isEmpty(), "never trusted across households");
  }
}
