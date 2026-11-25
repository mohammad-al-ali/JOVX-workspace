package com.jovx.api.legal.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.legal.dto.LegalDtos.AdminLegalDocumentView;
import com.jovx.api.legal.dto.LegalDtos.PublishRequest;
import com.jovx.api.legal.model.LegalModels.DocumentVersion;
import com.jovx.api.legal.model.LegalModels.LegalKey;
import com.jovx.api.legal.repository.LegalRepository;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class LegalDocumentServiceTest {
  final LegalRepository repository = mock(LegalRepository.class);
  final AdministrationAccess access = mock(AdministrationAccess.class);
  final Instant now = Instant.parse("2026-11-25T10:00:00.123456789Z");
  final UUID actor = UUID.randomUUID(), sid = UUID.randomUUID(), author = UUID.randomUUID();
  final LegalDocumentService service =
      new LegalDocumentService(
          repository,
          new TransactionTemplate(mock(PlatformTransactionManager.class)),
          access,
          Clock.fixed(now, ZoneOffset.UTC));
  /** Published versions, oldest first. */
  final List<DocumentVersion> rows = new ArrayList<>();

  @BeforeEach
  void inMemoryRows() {
    when(repository.latest(any(), any()))
        .thenAnswer(
            i -> rows.stream()
                .filter(r -> r.key() == i.getArgument(0) && r.locale().equals(i.getArgument(1)))
                .reduce((a, b) -> b));
    doAnswer(i -> rows.add(i.getArgument(0))).when(repository).insert(any());
    rows.add(new DocumentVersion(LegalKey.TERMS, "ar", 1, "Terms", "First.\n\nSecond.", now, null));
  }

  AdminLegalDocumentView publish(String locale, String title, String body, int expected) {
    return service.publish(actor, sid, "terms", new PublishRequest(locale, title, body, expected));
  }

  static String code(Runnable call) {
    return assertThrows(DomainException.class, call::run).code();
  }

  @Test
  void publishingAddsTheNextVersionRecordingWhoAndWhen() {
    var published = publish("ar", "  Terms ", "\r\nNew one.\r\n\r\nNew two.\r", 1);
    assertEquals(2, published.version());
    assertEquals("Terms", published.title());
    assertEquals("New one.\n\nNew two.", published.body());
    assertEquals(actor, published.publishedBy());
    assertEquals(Instant.parse("2026-11-25T10:00:00.123456Z"), published.updatedAt());
    assertEquals(2, rows.size());
    var order = inOrder(access, repository);
    order.verify(access).require(actor, sid, "legal.manage");
    order.verify(repository).lock(LegalKey.TERMS, "ar");
    order.verify(repository).latest(LegalKey.TERMS, "ar");
    order.verify(repository).insert(any());
  }

  @Test
  void aStaleVersionIsRefused() {
    publish("ar", "Terms", "Second admin.", 1);
    for (int stale : new int[] {0, 1, 3})
      assertEquals("LEGAL_DOCUMENT_VERSION_CONFLICT", code(() -> publish("ar", "Terms", "Mine.", stale)));
    assertEquals(2, rows.size());
  }

  @Test
  void repeatingAPublicationCreatesNothing() {
    var first = publish("ar", "Terms", "Changed.", 1);
    assertEquals(first, publish("ar", "Terms", "Changed.", 1), "retry of a lost answer");
    assertEquals(first, publish("ar", "Terms", "Changed.\r\n", 2), "current text sent again");
    assertEquals(2, rows.size());
    verify(repository, times(1)).insert(any());
  }

  @Test
  void identicalTextWithAnOlderVersionIsStillStale() {
    publish("ar", "Terms", "Changed.", 1);
    publish("ar", "Terms", "Changed again.", 2);
    assertEquals(
        "LEGAL_DOCUMENT_VERSION_CONFLICT", code(() -> publish("ar", "Terms", "Changed again.", 1)));
    assertEquals(3, rows.size());
  }

  @Test
  void restoringAnEarlierTextIsANewVersion() {
    publish("ar", "Terms", "Changed.", 1);
    assertEquals(3, publish("ar", "Terms", "First.\n\nSecond.", 2).version());
  }

  @Test
  void aNewLocaleStartsAtVersionOne() {
    assertEquals("LEGAL_DOCUMENT_VERSION_CONFLICT", code(() -> publish("ku", "T", "B", 1)));
    assertEquals(1, publish("ku", "T", "B", 0).version());
    assertEquals(1, publish("ku", "T", "B", 0).version(), "retried first publication");
    assertEquals(2, rows.size());
  }

  @Test
  void badInputIsRefusedWithoutWriting() {
    assertEquals("UNSUPPORTED_LOCALE", code(() -> publish("fr", "T", "B", 0)));
    assertEquals("UNSUPPORTED_LOCALE", code(() -> publish("AR", "T", "B", 1)));
    for (String title : List.of("   ", "a\nb", "a\u0000", "x".repeat(201)))
      assertEquals("LEGAL_TITLE_INVALID", code(() -> publish("ar", title, "B", 1)));
    for (String body : List.of(" \r\n ", "a\u0000b", "a\u0007", "a\uD800b", "x".repeat(50_001)))
      assertEquals("LEGAL_BODY_INVALID", code(() -> publish("ar", "T", body, 1)));
    assertEquals(
        "LEGAL_DOCUMENT_NOT_FOUND",
        code(() -> service.publish(actor, sid, "cookies", new PublishRequest("ar", "T", "B", 0))));
    verify(repository, never()).insert(any());
  }

  @Test
  void theLimitsThemselvesAndTabsAndEmojiAreAccepted() {
    assertEquals(2, publish("ar", "x".repeat(200), "x".repeat(50_000), 1).version());
    assertEquals(3, publish("ar", "T", "a\tb 😀", 2).version());
  }

  @Test
  void aRefusedActorWritesNothing() {
    var refusal = new IllegalStateException("denied");
    doThrow(refusal).when(access).require(actor, sid, "legal.manage");
    assertSame(refusal, assertThrows(IllegalStateException.class, () -> publish("ar", "T", "B", 1)));
    assertSame(refusal, assertThrows(IllegalStateException.class, () -> service.currentVersions(actor, sid)));
    assertSame(
        refusal,
        assertThrows(IllegalStateException.class, () -> service.history(actor, sid, "terms", "ar", null)));
    verifyNoInteractions(repository);
  }

  @Test
  void readingFallsBackToArabicAndNeverQueriesAnUnsupportedLocale() {
    when(repository.current(LegalKey.TERMS, "ar", "ar")).thenReturn(Optional.of(rows.getFirst()));
    when(repository.current(LegalKey.TERMS, "ku", "ar")).thenReturn(Optional.of(rows.getFirst()));
    for (String locale : Arrays.asList(null, "ar", "ku", "fr", "AR", "", "a\u0000")) {
      var view = service.published("terms", locale);
      assertEquals("ar", view.locale(), String.valueOf(locale));
      assertEquals(1, view.version());
    }
    verify(repository).current(LegalKey.TERMS, "ku", "ar");
    verify(repository, times(6)).current(LegalKey.TERMS, "ar", "ar");
    verifyNoMoreInteractions(repository);
    verifyNoInteractions(access);
  }

  @Test
  void unknownKeysAndMissingDocumentsAreNotFound() {
    for (String key : List.of("cookies", "Terms", "PRIVACY", ""))
      assertEquals("LEGAL_DOCUMENT_NOT_FOUND", code(() -> service.published(key, "ar")));
    verifyNoInteractions(repository);
    assertEquals("LEGAL_DOCUMENT_NOT_FOUND", code(() -> service.published("privacy", "ar")));
  }

  @Test
  void historyPagesOneSupportedLocale() {
    service.history(actor, sid, "privacy", "ar", null);
    verify(repository).history(LegalKey.PRIVACY, "ar", Integer.MAX_VALUE, 20);
    service.history(actor, sid, "privacy", "en", 7);
    verify(repository).history(LegalKey.PRIVACY, "en", 7, 20);
    assertEquals("UNSUPPORTED_LOCALE", code(() -> service.history(actor, sid, "privacy", "fr", null)));
    verify(repository, times(2)).history(any(), any(), anyInt(), anyInt());
  }
}
