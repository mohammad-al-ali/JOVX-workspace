package com.jovx.api.membership.service;

import static com.jovx.api.security.TestPins.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.membership.dto.MembershipDtos.*;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.*;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.mockito.InOrder;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** The recovery code printed with a card: typed by the seller at the sale and kept through the claim. */
class PrintedRecoveryCodeSaleTest {
  private static final Instant NOW = Instant.parse("2026-12-08T09:00:00Z");
  private static final String CARD = "JVXC-ABCDEF0123456789";
  private static final String PHONE = "+12025550100";
  private static final String TYPED = "rc abcd efgh jkmn";
  private final MembershipRepository repository = mock(MembershipRepository.class);
  private final MemberAccounts accounts = mock(MemberAccounts.class);
  private final PlatformTransactionManager transactions = mock(PlatformTransactionManager.class);
  private final TransactionTemplate tx = new TransactionTemplate(transactions);
  private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
  private final MembershipAdminService admin = new MembershipAdminService(repository, mock(AdministrationAccess.class),
      accounts, mock(AccountDirectory.class), tx, clock, mock(MembershipNotices.class));
  private final MemberSelfService self = new MemberSelfService(repository, mock(FamilyAccountRepository.class), accounts,
      mock(AccountDirectory.class), mock(ActorAccess.class), mock(ImageStore.class), tx, clock);
  private final UUID actor = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final UUID member = UUID.randomUUID();
  private final UUID request = UUID.randomUUID();
  private final Plan plan = new Plan(UUID.randomUUID(), "Gold", 5000, "SYP", 6, 0, true);
  private final PrintedRecoveryCode printed = new PrintedRecoveryCode("{bcrypt}printed");

  private SellMembershipRequest sale(String recoveryCode) {
    return new SellMembershipRequest(request, "Member", PHONE, CARD, recoveryCode, plan.id(),
        new PaymentRequest(PaymentMethod.CASH, null));
  }

  private Card card(CardStatus status, UUID holder) {
    return new Card(UUID.randomUUID(), CARD, "batch", status, holder, NOW, null, null);
  }

  private static String refusal(Runnable call) {
    return assertThrows(DomainException.class, call::run).getMessage();
  }

  @Test
  void theSaleCreatesTheAccountWithTheCodeTheSellerTyped() {
    when(accounts.printedRecoveryCode(TYPED)).thenReturn(printed);
    when(repository.paymentByRequest(request)).thenReturn(Optional.empty());
    when(repository.plan(plan.id())).thenReturn(Optional.of(plan));
    when(repository.cardByCodeForUpdate(CARD)).thenReturn(Optional.of(card(CardStatus.IN_STOCK, null)));
    when(repository.nextMemberNumberValue()).thenReturn("7");
    when(accounts.createUnclaimed("Member", PHONE, printed)).thenReturn(member);

    assertEquals(member, admin.sell(actor, session, sale(TYPED)).memberId());

    // Hashing is slow: it is over before the transaction starts.
    InOrder order = inOrder(accounts, transactions);
    order.verify(accounts).printedRecoveryCode(TYPED);
    order.verify(transactions).getTransaction(any());
    order.verify(accounts).createUnclaimed("Member", PHONE, printed);
    verify(accounts, never()).recoveryCodeMatches(any(), anyString());
  }

  @Test
  void aSaleWithoutCodeOrPaymentIsRecordedAsCashWithNoStoredCode() {
    when(repository.paymentByRequest(request)).thenReturn(Optional.empty());
    when(repository.plan(plan.id())).thenReturn(Optional.of(plan));
    when(repository.cardByCodeForUpdate(CARD)).thenReturn(Optional.of(card(CardStatus.IN_STOCK, null)));
    when(repository.nextMemberNumberValue()).thenReturn("7");
    when(accounts.createUnclaimed("Member", PHONE, null)).thenReturn(member);

    var sold = admin.sell(actor, session,
        new SellMembershipRequest(request, "Member", PHONE, CARD, "  ", plan.id(), null));

    assertEquals(PaymentMethod.CASH, sold.payment().method());
    verify(accounts, never()).printedRecoveryCode(anyString());
  }

  @Test
  void whatCannotBeACodeSellsNothing() {
    when(accounts.printedRecoveryCode("12345")).thenThrow(new MemberAccounts.InvalidRecoveryCode());
    assertEquals("INVALID_RECOVERY_CODE", refusal(() -> admin.sell(actor, session, sale("12345"))));
    verifyNoInteractions(repository, transactions);
  }

  @Test
  void aRetriedSaleReplaysOnlyWithTheSameCode() {
    when(accounts.printedRecoveryCode(anyString())).thenReturn(printed);
    var payment = new Payment(UUID.randomUUID(), request, member, plan.id(), PaymentKind.SALE, 5000, "SYP",
        PaymentMethod.CASH, null, null, NOW.plus(Duration.ofDays(180)), actor, NOW);
    when(repository.paymentByRequest(request)).thenReturn(Optional.of(payment));
    when(repository.cardOf(member)).thenReturn(Optional.of(card(CardStatus.ASSIGNED, member)));
    when(repository.member(member)).thenReturn(Optional.of(new Member(member, "JVX-000007", plan.id(), NOW, payment.newExpiresAt())));
    when(repository.plan(plan.id())).thenReturn(Optional.of(plan));
    when(accounts.phoneMatches(member, PHONE)).thenReturn(true);
    when(accounts.recoveryCodeMatches(member, TYPED)).thenReturn(true);

    assertEquals(member, admin.sell(actor, session, sale(TYPED)).memberId());
    assertEquals("REQUEST_ID_REUSED", refusal(() -> admin.sell(actor, session, sale("RC-WXYZ-2345-6789"))));
    verify(accounts, never()).createUnclaimed(any(), any(), any());
  }

  @Test
  void theClaimAnswersNoCodeWhenTheAccountKeepsThePrintedOne() {
    when(repository.cardByCodeForUpdate(CARD)).thenReturn(Optional.of(card(CardStatus.ASSIGNED, member)));
    when(accounts.phoneMatches(member, PHONE)).thenReturn(true);
    when(accounts.unclaimed(member)).thenReturn(true);
    when(accounts.claim(member, OK_PIN)).thenReturn(Optional.empty());
    var kept = self.claim(new ClaimRequest(CARD, PHONE, OK_PIN));
    assertNull(kept.recoveryCode());

    // A membership sold before cards carried a code.
    when(accounts.claim(member, OK_PIN)).thenReturn(Optional.of(new IssuedRecoveryCode("RC-ABCD-EFGH-JKMN")));
    var issued = self.claim(new ClaimRequest(CARD, PHONE, OK_PIN));
    assertEquals("RC-ABCD-EFGH-JKMN", issued.recoveryCode());
    assertFalse(issued.toString().contains("ABCD"));
    assertFalse(sale(TYPED).toString().contains("abcd"));
  }

  /** A weak PIN is input validation: refused before the card is read, for a valid card and an unknown one alike. */
  @Test
  void aWeakPinIsRefusedBeforeTheCardIsLookedUpWhateverTheCard() {
    when(repository.cardByCodeForUpdate(CARD)).thenReturn(Optional.of(card(CardStatus.ASSIGNED, member)));
    when(accounts.phoneMatches(member, PHONE)).thenReturn(true);
    when(accounts.unclaimed(member)).thenReturn(true);
    for (String code : List.of(CARD, "JVXC-0000000000000000", "not a card", "")) {
      var failure = assertThrows(WeakPinException.class, () -> self.claim(new ClaimRequest(code, PHONE, weakPin())), code);
      assertEquals("PIN_TOO_WEAK", failure.getMessage());
    }
    verifyNoInteractions(repository);
    verifyNoInteractions(transactions);
    verify(accounts, never()).claim(any(), anyString());
    verify(accounts, never()).phoneMatches(any(), anyString());
    verify(accounts, never()).unclaimed(any());
  }
}
