package com.jovx.api.accountdeletion;

import com.jovx.api.common.i18n.LocalizedText;
import com.jovx.api.membership.repository.RenewalRequestRepository;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.membership.service.MemberAccessPolicy;
import com.jovx.api.membership.service.FamilyAccountService;
import com.jovx.api.membership.service.MemberErasureService;
import com.jovx.api.membership.service.MemberScanService;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.notifications.model.NotificationModels.*;
import com.jovx.api.notifications.repository.NotificationRepository;
import com.jovx.api.notifications.service.NotificationService;
import com.jovx.api.points.repository.PointsRepository;
import com.jovx.api.points.service.PointsCreditService;
import com.jovx.api.sales.repository.CartRepository;
import com.jovx.api.sales.repository.SalesRepository;
import com.jovx.api.sales.service.SalesErasureService;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.ErasedAccounts;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

/** Each module's part of a deletion, without a database. */
class ErasurePortsTest {
  private static final Instant NOW = Instant.parse("2026-11-25T09:00:00Z");
  private final UUID member = UUID.randomUUID();
  private final UUID admin = UUID.randomUUID();
  private final MembershipRepository memberships = mock(MembershipRepository.class);
  private final ObjectDeletions deletions = mock(ObjectDeletions.class);
  private final FamilyAccountService families = mock(FamilyAccountService.class);
  private final RenewalRequestRepository renewalRequests = mock(RenewalRequestRepository.class);

  @BeforeEach
  void insideATransaction() {
    TransactionSynchronizationManager.setActualTransactionActive(true);
  }

  @AfterEach
  void leaveIt() {
    TransactionSynchronizationManager.setActualTransactionActive(false);
  }

  private Member row() {
    return new Member(member, "JVX-000001", UUID.randomUUID(), NOW.minusSeconds(3600), NOW.plusSeconds(3600));
  }

  @Test
  void membershipRetiresTheCardAndMarksTheRowLastBecauseItThenAcceptsNoChange() {
    when(memberships.memberForUpdate(member)).thenReturn(Optional.of(row()));
    when(memberships.avatarKey(member)).thenReturn("avatars/a/b.jpg");

    var picture = new MemberErasureService(memberships, deletions, families, renewalRequests).erase(member, admin, NOW);

    assertEquals(Optional.of("avatars/a/b.jpg"), picture);
    verify(renewalRequests).closeFor(member, NOW);
    var order = inOrder(memberships, deletions);
    order.verify(memberships).memberForUpdate(member);
    order.verify(memberships).avatarKey(member);
    order.verify(memberships).retireCard(member, NOW);
    order.verify(memberships).dropAllScanTokens(member);
    order.verify(memberships).dropOfflineDevices(member);
    order.verify(memberships).event(member, admin, "ACCOUNT_DELETED", NOW);
    order.verify(memberships).eraseMember(member, NOW);
    order.verify(deletions).schedule("avatars/a/b.jpg", NOW);
    verify(deletions, never()).deleteNow(any());
  }

  @Test
  void afterTheCommitThePictureIsRemovedThroughTheRetriedQueue() {
    new MemberErasureService(memberships, deletions, families, renewalRequests).discardPicture("avatars/a/b.jpg");
    verify(deletions).deleteNow("avatars/a/b.jpg");
  }

  @Test
  void aQrTokenHoldsItsMemberBeforeTheTokenRowIsTaken() {
    when(memberships.scanTokenMember(anyString())).thenReturn(Optional.of(member));
    var scans = new MemberScanService(memberships, mock(FamilyAccountRepository.class),
        mock(com.jovx.api.membership.service.OfflineCodeService.class), Clock.fixed(NOW, ZoneOffset.UTC));
    assertTrue(scans.consumeQr("JX2.token", NOW).isEmpty());
    var order = inOrder(memberships);
    order.verify(memberships).scanTokenMember(anyString());
    order.verify(memberships).holdMember(member);
    order.verify(memberships).consumeScanToken(anyString(), any());
  }

  private static String anyString() {
    return org.mockito.ArgumentMatchers.anyString();
  }

  @Test
  void aSaleHoldsTheMemberBeforeReadingWhetherTheyStillExist() {
    var card = new Card(UUID.randomUUID(), "CODE-1234", "batch", CardStatus.ASSIGNED, member, NOW, NOW, null);
    when(memberships.card(card.id())).thenReturn(Optional.of(card));
    var scans = new MemberScanService(memberships, mock(FamilyAccountRepository.class),
        mock(com.jovx.api.membership.service.OfflineCodeService.class), Clock.fixed(NOW, ZoneOffset.UTC));

    assertTrue(scans.holdForSale(card.id()).isEmpty(), "a deleted membership is not found");
    var order = inOrder(memberships);
    order.verify(memberships).holdMember(member);
    order.verify(memberships).member(member);

    when(memberships.member(member)).thenReturn(Optional.of(row()));
    assertTrue(scans.holdForSale(card.id()).orElseThrow().canTransact());
  }

  @Test
  void aDeletedMembershipCannotSignInButStillPinsTheAccountToItsRole() {
    when(memberships.hasMemberRecord(member)).thenReturn(true);
    var policy = new MemberAccessPolicy(memberships, Clock.fixed(NOW, ZoneOffset.UTC));
    assertFalse(policy.allowed(member, "MEMBER"));
    assertFalse(policy.permits(member, "ADMIN"));
    assertFalse(policy.canTransact(member));
  }

  @Test
  void pointsAreForfeitedWithOneNewLedgerRow() {
    var repository = mock(PointsRepository.class);
    var reference = UUID.randomUUID();
    when(repository.lockAccount(member, NOW)).thenReturn(450L);
    assertEquals(450, new PointsCreditService(repository).forfeitAll(member, reference, NOW));
    verify(repository).append(member, -450, 0, "ACCOUNT_DELETED", reference, NOW);
  }

  @Test
  void anEmptyBalanceAddsNoLedgerRow() {
    var repository = mock(PointsRepository.class);
    assertEquals(0, new PointsCreditService(repository).forfeitAll(member, UUID.randomUUID(), NOW));
    verify(repository, never()).append(any(), anyLong(), anyLong(), any(), any(), any());
  }

  private static long anyLong() {
    return org.mockito.ArgumentMatchers.anyLong();
  }

  @Test
  void aDeletedAccountReceivesNoNewNotification() {
    var repository = mock(NotificationRepository.class);
    var erased = mock(ErasedAccounts.class);
    when(repository.setting(Notifier.MEMBER_MESSAGE))
        .thenReturn(Optional.of(new EventSetting(Notifier.MEMBER_MESSAGE, Audience.MEMBER, true)));
    var service = new NotificationService(repository, mock(ActorAccess.class),
        new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC), erased);

    when(erased.erased(member)).thenReturn(true);
    service.notify(member, Notifier.MEMBER_MESSAGE, LocalizedText.literal("title"), LocalizedText.literal("body"), Map.of(), NOW);
    verify(repository, never()).insert(any());

    when(erased.erased(member)).thenReturn(false);
    service.notify(member, Notifier.MEMBER_MESSAGE, LocalizedText.literal("title"), LocalizedText.literal("body"), Map.of(), NOW);
    verify(repository).insert(any());
  }

  @Test
  void salesClosesOpenCancellationsAndRemovesTheirReasonsInOneStep() {
    var repository = mock(SalesRepository.class);
    var carts = mock(CartRepository.class);
    new SalesErasureService(repository, carts).eraseMember(member, NOW);
    verify(carts).erase(member);
    verify(repository).closeCancellations(member, NOW);
    verifyNoMoreInteractions(repository);
  }

  @Test
  void noPortActsOutsideTheCallersTransaction() {
    TransactionSynchronizationManager.setActualTransactionActive(false);
    var membership = new MemberErasureService(memberships, deletions, families, renewalRequests);
    var sales = mock(SalesRepository.class);
    assertThrows(IllegalStateException.class, () -> membership.lockForErasure(member));
    assertThrows(IllegalStateException.class, () -> membership.erase(member, admin, NOW));
    assertThrows(IllegalStateException.class, () -> new SalesErasureService(sales, mock(CartRepository.class)).eraseMember(member, NOW));
    verifyNoInteractions(memberships, sales);
  }
}
