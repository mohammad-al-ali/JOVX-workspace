package com.jovx.api.membership.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.membership.dto.MembershipDtos.BirthDateRequest;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.*;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class MemberSelfServiceTest {
  private static final Instant NOW = Instant.parse("2026-11-25T09:00:00Z");
  private final MembershipRepository repository = mock(MembershipRepository.class);
  private final AccountDirectory directory = mock(AccountDirectory.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final ImageStore images = mock(ImageStore.class);
  private final MemberSelfService service = new MemberSelfService(repository, mock(MemberAccounts.class), directory,
      actors, images, new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID member = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final UUID planId = UUID.randomUUID();

  @BeforeEach
  void aMember() {
    var row = new Member(member, "JVX-000001", planId, NOW.minus(Duration.ofDays(30)), NOW.plus(Duration.ofDays(10)));
    when(repository.member(member)).thenReturn(Optional.of(row));
    when(repository.memberForUpdate(member)).thenReturn(Optional.of(row));
  }

  private void change(String value) {
    service.changeBirthDate(member, session, new BirthDateRequest(value));
  }

  @Test
  void profileCarriesTheAccountDetailsWithoutTheFullCardCode() {
    var created = NOW.minus(Duration.ofDays(31));
    var claimed = NOW.minus(Duration.ofDays(29));
    var card = new Card(UUID.randomUUID(), "JVXC-SECRET-1234", "batch", CardStatus.ASSIGNED, member, created,
        created.plusSeconds(60), null);
    when(directory.summaries(List.of(member))).thenReturn(Map.of(member,
        new AccountDirectory.AccountSummary(member, "Member name", "+12025550100", "ACTIVE", created)));
    when(repository.cardOf(member)).thenReturn(Optional.of(card));
    when(repository.plan(planId)).thenReturn(Optional.of(new Plan(planId, "Gold", 1900, "SYP", 6, 5, true)));
    when(repository.birthDate(member)).thenReturn(LocalDate.of(1990, 5, 17));
    when(repository.claimedAt(member)).thenReturn(Optional.of(claimed));
    // Newest first, as the repository answers: the renewal at a discount, then the first sale.
    when(repository.payments(member)).thenReturn(List.of(
        payment(PaymentKind.RENEWAL, 1500, NOW.minus(Duration.ofDays(30))),
        payment(PaymentKind.SALE, 1900, NOW.minus(Duration.ofDays(400)))));

    var me = service.profile(member, session);

    assertEquals("+12025550100", me.phone());
    assertEquals(LocalDate.of(1990, 5, 17), me.birthDate());
    assertNull(me.avatarUrl());
    assertEquals("ACTIVE", me.accountStatus());
    assertEquals(created, me.accountCreatedAt());
    assertEquals(claimed, me.claimedAt());
    assertEquals(10, me.daysRemaining());
    assertEquals(planId, me.planId());
    assertEquals(5, me.familySlots());
    assertEquals(1500L, me.paidAmount(), "what was really paid, not the plan's price of 1900");
    assertEquals("SYP", me.paidCurrency());
    assertEquals(card.id(), me.card().id());
    assertEquals(card.assignedAt(), me.card().assignedAt());
    assertFalse(me.card().maskedCode().contains("SECRET"));
    assertFalse(me.toString().contains("+12025550100"));
    assertFalse(me.toString().contains("1990"));
    assertFalse(me.toString().contains("Member name"));
    verify(actors).requireRole(member, session, "MEMBER");
  }

  private Payment payment(PaymentKind kind, long amount, Instant at) {
    return new Payment(UUID.randomUUID(), UUID.randomUUID(), member, planId, kind, amount, "SYP", PaymentMethod.CASH,
        null, null, NOW.plus(Duration.ofDays(10)), UUID.randomUUID(), at);
  }

  @Test
  void aFreeMembershipReadsAPaidAmountOfZeroAndNoPaymentReadsNull() {
    assertNull(service.profile(member, session).paidAmount());
    assertNull(service.profile(member, session).paidCurrency());

    when(repository.payments(member)).thenReturn(List.of(payment(PaymentKind.SALE, 0, NOW)));
    assertEquals(0L, service.profile(member, session).paidAmount());
  }

  @Test
  void profileCarriesThePublicAddressOfTheStoredPicture() {
    when(repository.avatarKey(member)).thenReturn("avatars/a/b.jpg");
    when(images.publicUrl("avatars/a/b.jpg")).thenReturn("https://img.test/avatars/a/b.jpg");
    assertEquals("https://img.test/avatars/a/b.jpg", service.profile(member, session).avatarUrl());
  }

  @Test
  void aNewBirthDateIsStoredAndAuditedWithoutItsValue() {
    change("1990-05-17");
    verify(repository).updateBirthDate(member, LocalDate.of(1990, 5, 17));
    verify(repository).event(member, member, "BIRTH_DATE_CHANGED", NOW);
  }

  @Test
  void clearingIsStoredAndAudited() {
    when(repository.birthDate(member)).thenReturn(LocalDate.of(1990, 5, 17));
    change(null);
    verify(repository).updateBirthDate(member, null);
    verify(repository).event(member, member, "BIRTH_DATE_CLEARED", NOW);
  }

  @Test
  void repeatingTheStoredValueChangesAndRecordsNothing() {
    change(null);
    when(repository.birthDate(member)).thenReturn(LocalDate.of(1990, 5, 17));
    change("1990-05-17");
    verify(repository, never()).updateBirthDate(any(), any());
    verify(repository, never()).event(any(), any(), any(), any());
  }

  @Test
  void rangeAndCalendarFailuresStoreNothing() {
    for (String date : List.of("2026-11-25", "2027-01-01", "1906-11-24"))
      assertEquals("BIRTH_DATE_INVALID", assertThrows(DomainException.class, () -> change(date)).code(), date);
    for (String date : List.of("2001-02-29", "1990-13-01", "1990-00-10")) {
      var failure = assertThrows(DomainException.class, () -> change(date), date);
      assertEquals("INVALID_REQUEST", failure.code(), date);
      assertEquals(DomainException.Kind.INVALID, failure.kind());
    }
    verify(repository, never()).updateBirthDate(any(), any());
  }

  @Test
  void theRoleIsRecheckedBeforeAnythingIsRead() {
    doThrow(new IllegalStateException("refused")).when(actors).requireRole(member, session, "MEMBER");
    assertThrows(IllegalStateException.class, () -> change("1990-05-17"));
    verifyNoInteractions(repository);
  }

  @Test
  void requestAndAccountRecordsDoNotPrintPersonalData() {
    assertFalse(new BirthDateRequest("1990-05-17").toString().contains("1990"));
    assertFalse(new AccountDirectory.AccountSummary(member, "Member name", "+12025550100", "ACTIVE", NOW)
        .toString().contains("+12025550100"));
  }
}
