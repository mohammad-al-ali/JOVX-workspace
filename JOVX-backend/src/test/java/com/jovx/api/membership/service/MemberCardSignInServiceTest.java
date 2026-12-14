package com.jovx.api.membership.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.membership.dto.MembershipDtos.*;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.*;
import java.time.Instant;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/** What a scan of the printed card tells the app, and who may sign in with it. */
class MemberCardSignInServiceTest {
  private static final String CODE = "JVXC-ABCD1234";
  private static final String PIN = "048291";
  private final MembershipRepository repository = mock(MembershipRepository.class);
  private final MemberAccounts accounts = mock(MemberAccounts.class);
  private final AccountDirectory directory = mock(AccountDirectory.class);
  private final CardSignIn signIn = mock(CardSignIn.class);
  private final MemberCardSignInService service = new MemberCardSignInService(repository, accounts, directory, signIn);
  private final UUID member = UUID.randomUUID();
  private final LoginResult session = new LoginResult(true, new LoginResult.AccountView(member, "MEMBER"),
      new LoginResult.TokenPair("a", "r", 60, 1, "bearer", Instant.parse("2026-12-21T00:00:00Z")));
  private CardStatus status = CardStatus.ASSIGNED;
  private UUID holder = member;
  private String accountStatus = "ACTIVE";
  private boolean unclaimed;

  @BeforeEach
  void anAssignedCard() {
    when(repository.cardByCode(anyString())).thenReturn(Optional.empty());
    when(repository.cardByCode(CODE)).thenAnswer(i -> Optional.of(new Card(UUID.randomUUID(), CODE, null, status, holder,
        Instant.parse("2026-12-01T00:00:00Z"), holder == null ? null : Instant.parse("2026-12-02T00:00:00Z"), null)));
    when(directory.summaries(any())).thenAnswer(i -> Map.of(member,
        new AccountDirectory.AccountSummary(member, "Name", "+12025550100", accountStatus, Instant.parse("2026-12-01T00:00:00Z"))));
    when(accounts.unclaimed(any())).thenAnswer(i -> unclaimed);
    when(signIn.rejectUnknownCard(anyString())).thenThrow(new IllegalStateException("401 INVALID_CREDENTIALS"));
    when(signIn.signInWithCard(member, PIN)).thenReturn(session);
  }

  private CardSignInState state(String code) {
    return service.state(new CardStateRequest(code)).state();
  }

  private DomainException suspended() {
    return assertThrows(DomainException.class, () -> service.login(new CardLoginRequest(CODE, PIN)));
  }

  @Test
  void aCardOfAnActivatedMemberIsActivated() {
    assertEquals(CardSignInState.ACTIVATED, state(CODE));
  }

  @Test
  void aCardOfAMemberWhoNeverSetAPinIsNew() {
    unclaimed = true;
    assertEquals(CardSignInState.NEW, state(CODE));
  }

  @Test
  void aSuspendedCardIsSuspendedWhetherOrNotTheAccountWasActivated() {
    status = CardStatus.SUSPENDED;
    assertEquals(CardSignInState.SUSPENDED, state(CODE));
    unclaimed = true;
    assertEquals(CardSignInState.SUSPENDED, state(CODE), "suspended wins over new");
  }

  @Test
  void theCodeIsNormalisedLikeTheClaimDoes() {
    assertEquals(CardSignInState.ACTIVATED, state("  " + CODE + "\n"));
    verify(repository).cardByCode(CODE);
  }

  @Test
  void aMalformedAnUnknownAndAnUnassignedCardAreTheSameAnswer() {
    holder = null;
    status = CardStatus.IN_STOCK;
    var unassigned = state(CODE);
    var unknown = state("JVXC-NOT-IN-THE-TABLE");
    for (String malformed : new String[] {"", "   ", "a b", "ab", "x".repeat(129), "bad code!", "JVXC-1\u0000"})
      assertEquals(unknown, state(malformed), malformed);
    assertEquals(CardSignInState.UNKNOWN, unknown);
    assertEquals(unknown, unassigned);
    assertEquals(CardSignInState.UNKNOWN, service.state(new CardStateRequest(null)).state());
  }

  @Test
  void aDeletedAccountsCardIsNotRecognisedEvenThoughTheErasureSuspendedIt() {
    accountStatus = "DELETED";
    status = CardStatus.SUSPENDED;
    assertEquals(CardSignInState.UNKNOWN, state(CODE));
    when(directory.summaries(any())).thenReturn(Map.of());
    assertEquals(CardSignInState.UNKNOWN, state(CODE), "an account the directory does not know");
  }

  @Test
  void theStateIsReadOnlyAndNeverSignsAnyoneIn() {
    state(CODE);
    verifyNoInteractions(signIn);
    verify(accounts, never()).claim(any(), anyString());
  }

  @Test
  void aSuspendedCardIsRefusedBeforeAnyPinCheck() {
    status = CardStatus.SUSPENDED;
    var refused = suspended();
    assertEquals(DomainException.Kind.CONFLICT, refused.kind());
    assertEquals("CARD_SUSPENDED", refused.code());
    verifyNoInteractions(signIn); // so no attempt is counted
  }

  @Test
  void aSuspendedCardOfAnAccountThatWasNeverActivatedIsStillSuspended() {
    status = CardStatus.SUSPENDED;
    unclaimed = true;
    assertEquals("CARD_SUSPENDED", suspended().code());
    verifyNoInteractions(signIn);
  }

  @Test
  void theRightCardSignsTheCardsMemberInWithThePin() {
    assertSame(session, service.login(new CardLoginRequest(" " + CODE + " ", PIN)));
    verify(signIn).signInWithCard(member, PIN);
    verify(signIn, never()).rejectUnknownCard(anyString());
  }

  @Test
  void aWrongPinIsTheSecurityModulesToCountSoItIsPassedOnUnjudged() {
    when(signIn.signInWithCard(member, "000000")).thenThrow(new IllegalStateException("401 or 423 from security"));
    var thrown = assertThrows(IllegalStateException.class, () -> service.login(new CardLoginRequest(CODE, "000000")));
    assertEquals("401 or 423 from security", thrown.getMessage());
  }

  @Test
  void aMalformedAnUnknownAnUnassignedAndANeverActivatedCardFailTheSameWayAtTheSameCost() {
    var failures = new ArrayList<String>();
    failures.add(thrownBy(new CardLoginRequest("a b", PIN)));
    failures.add(thrownBy(new CardLoginRequest("JVXC-NOT-IN-THE-TABLE", PIN)));
    holder = null;
    status = CardStatus.IN_STOCK;
    failures.add(thrownBy(new CardLoginRequest(CODE, PIN)));
    holder = member;
    status = CardStatus.ASSIGNED;
    unclaimed = true;
    failures.add(thrownBy(new CardLoginRequest(CODE, PIN)));
    accountStatus = "DELETED";
    unclaimed = false;
    failures.add(thrownBy(new CardLoginRequest(CODE, PIN)));
    assertEquals(Set.of("401 INVALID_CREDENTIALS"), new HashSet<>(failures));
    verify(signIn, times(5)).rejectUnknownCard(PIN); // each spends the PIN check an unknown phone spends
    verify(signIn, never()).signInWithCard(any(), anyString());
  }

  private String thrownBy(CardLoginRequest request) {
    return assertThrows(RuntimeException.class, () -> service.login(request)).getMessage();
  }

  @Test
  void theRequestsNeverPrintTheCodeOrThePin() {
    assertFalse(new CardLoginRequest(CODE, PIN).toString().contains(PIN));
    assertFalse(new CardLoginRequest(CODE, PIN).toString().contains(CODE));
    assertFalse(new CardStateRequest(CODE).toString().contains(CODE));
  }
}
