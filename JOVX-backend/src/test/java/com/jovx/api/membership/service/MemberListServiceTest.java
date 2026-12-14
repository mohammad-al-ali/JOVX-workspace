package com.jovx.api.membership.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.membership.dto.MembershipDtos.MemberSummary;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AccountDirectory.AccountSummary;
import com.jovx.api.security.api.AdministrationAccess;
import com.jovx.api.security.api.MemberAccounts;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The staff member list: what the service asks of the database and of the security module for each filter, how a
 * row becomes a summary, and the bounds. The SQL itself is covered by MemberListPostgresTest and PartnerJourneyTest
 * (they need PostgreSQL); the HTTP binding by MemberListHttpTest.
 */
class MemberListServiceTest {
  static final Instant NOW = Instant.parse("2026-12-14T09:00:00Z");
  final UUID staff = UUID.randomUUID(), sid = UUID.randomUUID();
  final MembershipRepository repository = mock(MembershipRepository.class);
  final AccountDirectory directory = mock(AccountDirectory.class);
  final AdministrationAccess access = mock(AdministrationAccess.class);
  final Plan gold = new Plan(UUID.randomUUID(), "Gold", 5000, "SYP", 6, 0, true);
  MembershipAdminService service;

  @BeforeEach
  void setUp() {
    service = new MembershipAdminService(repository, access, mock(MemberAccounts.class), directory,
        new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC),
        mock(MembershipNotices.class));
    when(repository.plans(false)).thenReturn(List.of(gold));
    when(repository.memberPage(any(), anyInt(), anyInt())).thenReturn(List.of());
    when(repository.cardsOf(any())).thenReturn(Map.of());
    when(directory.summaries(any())).thenReturn(Map.of());
  }

  static MemberListFilter none() {
    return new MemberListFilter(null, null, null, null, null);
  }

  MemberFilter asked(MemberListFilter criteria, int offset, int limit) {
    service.search(staff, sid, criteria, offset, limit);
    var captured = ArgumentCaptor.forClass(MemberFilter.class);
    verify(repository).memberPage(captured.capture(), eq(offset), eq(limit));
    return captured.getValue();
  }

  static String refusal(Runnable call) {
    return assertThrows(DomainException.class, call::run).code();
  }

  Member member(String number, Instant expires) {
    return new Member(UUID.randomUUID(), number, gold.id(), expires.minus(Duration.ofDays(180)), expires);
  }

  // ---- filters reach the database as they were asked ----

  @Test
  void noFilterAsksForTheNewestPageWithoutTouchingTheIdentityData() {
    var filter = asked(none(), 0, 50);
    assertNull(filter.identityMatches());
    assertNull(filter.number());
    assertNull(filter.state());
    assertNull(filter.activated());
    assertNull(filter.pending());
    assertNull(filter.card());
    assertNull(filter.planId());
    assertEquals(NOW, filter.now());
    verify(access).require(staff, sid, "member.manage");
    verify(directory, never()).searchAll(any(), any());
    verify(directory, never()).pending(any());
  }

  @Test
  void aSearchTextMatchesTheMemberNumberAndTheIdentityOfMemberAccounts() {
    var hits = Set.of(UUID.randomUUID(), UUID.randomUUID());
    when(directory.searchAll("MEMBER", "jvx-0012")).thenReturn(hits);
    var filter = asked(new MemberListFilter("  jvx-0012 ", null, null, null, null), 0, 50);
    assertEquals(hits, filter.identityMatches());
    assertEquals("jvx-0012", filter.number());
  }

  @Test
  void aTextWithNoNumberCharactersOnlySearchesIdentity() {
    // An Arabic name used to turn into the number pattern "%%" and list every member.
    var hits = Set.of(UUID.randomUUID());
    when(directory.searchAll("MEMBER", "سارة")).thenReturn(hits);
    var filter = asked(new MemberListFilter("سارة", null, null, null, null), 0, 50);
    assertNull(filter.number());
    assertEquals(hits, filter.identityMatches());
  }

  @Test
  void aTextOfOnlySymbolsMatchesNothingInsteadOfEveryone() {
    when(directory.searchAll("MEMBER", "%_%")).thenReturn(Set.of());
    var filter = asked(new MemberListFilter("%_%", null, null, null, null), 0, 50);
    assertNull(filter.number());
    assertEquals(Set.of(), filter.identityMatches());
  }

  @Test
  void aBlankTextIsNoSearch() {
    var filter = asked(new MemberListFilter("   ", null, null, null, null), 0, 50);
    assertNull(filter.identityMatches());
    assertNull(filter.number());
    verify(directory, never()).searchAll(any(), any());
  }

  @Test
  void stateIsComparedWithTheClockOfTheService() {
    assertEquals(MembershipState.ACTIVE,
        asked(new MemberListFilter(null, MembershipState.ACTIVE, null, null, null), 0, 50).state());
    clearInvocations(repository);
    var expired = asked(new MemberListFilter(null, MembershipState.EXPIRED, null, null, null), 0, 50);
    assertEquals(MembershipState.EXPIRED, expired.state());
    assertEquals(NOW, expired.now());
  }

  @Test
  void activationAsksTheSecurityModuleWhichMemberAccountsArePending() {
    var pending = Set.of(UUID.randomUUID());
    when(directory.pending("MEMBER")).thenReturn(pending);
    var yes = asked(new MemberListFilter(null, null, true, null, null), 0, 50);
    assertEquals(Boolean.TRUE, yes.activated());
    assertEquals(pending, yes.pending());
    clearInvocations(repository);
    var no = asked(new MemberListFilter(null, null, false, null, null), 0, 50);
    assertEquals(Boolean.FALSE, no.activated());
    assertEquals(pending, no.pending());
  }

  @Test
  void cardAndPlanFiltersAreForwarded() {
    var filter = asked(new MemberListFilter(null, null, null, CardStatus.SUSPENDED, gold.id()), 0, 50);
    assertEquals(CardStatus.SUSPENDED, filter.card());
    assertEquals(gold.id(), filter.planId());
    clearInvocations(repository);
    assertEquals(CardStatus.ASSIGNED,
        asked(new MemberListFilter(null, null, null, CardStatus.ASSIGNED, null), 0, 50).card());
  }

  @Test
  void everyFilterTogetherIsOneRequestToTheDatabase() {
    var hits = Set.of(UUID.randomUUID());
    var pending = Set.of(UUID.randomUUID());
    when(directory.searchAll("MEMBER", "ahmad")).thenReturn(hits);
    when(directory.pending("MEMBER")).thenReturn(pending);
    var filter = asked(new MemberListFilter("ahmad", MembershipState.ACTIVE, false, CardStatus.ASSIGNED, gold.id()),
        40, 20);
    assertEquals(new MemberFilter("ahmad", hits, MembershipState.ACTIVE, NOW, gold.id(), CardStatus.ASSIGNED, false,
        pending), filter);
  }

  // ---- the page, as the staff app reads it ----

  @Test
  void aRowBecomesASummaryWithStateClaimedAndCardFromTheFixedClock() {
    var current = member("JVX-000003", NOW.plusSeconds(1));
    var justEnded = member("JVX-000002", NOW);
    var ended = member("JVX-000001", NOW.minusSeconds(1));
    when(repository.memberPage(any(), eq(0), eq(50))).thenReturn(List.of(current, justEnded, ended));
    when(directory.summaries(any())).thenReturn(Map.of(
        current.accountId(), new AccountSummary(current.accountId(), "Ahmad", "+963944000001", "ACTIVE", NOW),
        justEnded.accountId(), new AccountSummary(justEnded.accountId(), "Sara", "+963944000002", "PENDING", NOW)));
    var card = new Card(UUID.randomUUID(), "JVXC-AAAA", "batch", CardStatus.SUSPENDED, current.accountId(), NOW,
        NOW, NOW);
    when(repository.cardsOf(any())).thenReturn(Map.of(current.accountId(), card));

    var page = service.search(staff, sid, none(), 0, 50);

    assertEquals(List.of("JVX-000003", "JVX-000002", "JVX-000001"), page.stream().map(MemberSummary::memberNumber).toList());
    assertEquals(MembershipState.ACTIVE, page.get(0).state());
    assertEquals(MembershipState.EXPIRED, page.get(1).state(), "expired from the expiry instant on");
    assertEquals(MembershipState.EXPIRED, page.get(2).state());
    assertEquals(List.of(true, false, false), page.stream().map(MemberSummary::claimed).toList());
    assertEquals(CardStatus.SUSPENDED, page.get(0).cardStatus());
    assertNull(page.get(1).cardStatus());
    assertEquals("Gold", page.get(0).planName());
    assertEquals("Ahmad", page.get(0).name());
    assertEquals("", page.get(2).name(), "an account without identity data is an empty name, as before");
  }

  @Test
  void anOffsetBeyondTheEndIsAnEmptyPageNotAnError() {
    when(repository.memberPage(any(), eq(100000), eq(50))).thenReturn(List.of());
    assertEquals(List.of(), service.search(staff, sid, none(), 100000, 50));
    verify(directory).summaries(List.of());
  }

  @Test
  void theOrderOfThePageIsTheOrderTheDatabaseGave() {
    var a = member("JVX-000009", NOW.plusSeconds(9));
    var b = member("JVX-000008", NOW.plusSeconds(8));
    var c = member("JVX-000007", NOW.plusSeconds(7));
    when(repository.memberPage(any(), eq(0), eq(2))).thenReturn(List.of(a, b));
    when(repository.memberPage(any(), eq(2), eq(2))).thenReturn(List.of(c));
    var first = service.search(staff, sid, none(), 0, 2);
    var second = service.search(staff, sid, none(), 2, 2);
    assertEquals(List.of(a.accountId(), b.accountId(), c.accountId()),
        java.util.stream.Stream.concat(first.stream(), second.stream()).map(MemberSummary::id).toList());
  }

  // ---- bounds and permission ----

  @Test
  void boundsOfThePageAreEnforcedByTheService() {
    assertEquals("INVALID_REQUEST", refusal(() -> service.search(staff, sid, none(), -1, 50)));
    assertEquals("INVALID_REQUEST", refusal(() -> service.search(staff, sid, none(), 0, 0)));
    assertEquals("INVALID_REQUEST", refusal(() -> service.search(staff, sid, none(), 0, 101)));
    verifyNoInteractions(repository, directory);
    // The edges themselves are fine.
    service.search(staff, sid, none(), 0, 1);
    service.search(staff, sid, none(), 0, 100);
    verify(repository).memberPage(any(), eq(0), eq(1));
    verify(repository).memberPage(any(), eq(0), eq(100));
  }

  @Test
  void aCardStatusNoMemberCanHaveIsRefused() {
    assertEquals("INVALID_REQUEST",
        refusal(() -> service.search(staff, sid, new MemberListFilter(null, null, null, CardStatus.IN_STOCK, null), 0, 50)));
    verifyNoInteractions(repository, directory);
  }

  @Test
  void theListNeedsMemberManageInsideTheTransaction() {
    doThrow(new DomainException(DomainException.Kind.FORBIDDEN, "FORBIDDEN")).when(access)
        .require(staff, sid, "member.manage");
    assertEquals("FORBIDDEN", refusal(() -> service.search(staff, sid, none(), 0, 50)));
    verifyNoInteractions(repository, directory);
  }
}
