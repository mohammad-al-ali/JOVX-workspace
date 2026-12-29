package com.jovx.api.notifications.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.jovx.api.common.i18n.LocalizedText;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.notifications.model.NotificationModels.*;
import com.jovx.api.notifications.repository.NotificationRepository;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.ErasedAccounts;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.*;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

/** A notification is written in the recipient's language, and in Arabic where that language has no text. */
class NotificationLanguageTest {
  private static final Instant NOW = Instant.parse("2026-12-29T09:00:00Z");
  private final NotificationRepository repository = mock(NotificationRepository.class);
  private final NotificationService service = new NotificationService(repository, mock(ActorAccess.class),
      new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC),
      mock(ErasedAccounts.class));
  private final UUID account = UUID.randomUUID();

  @BeforeEach
  void inATransaction() {
    TransactionSynchronizationManager.setActualTransactionActive(true);
    when(repository.setting(Notifier.SUPPORT_REPLY))
        .thenReturn(Optional.of(new EventSetting(Notifier.SUPPORT_REPLY, Audience.MEMBER, true)));
  }

  @AfterEach
  void done() {
    TransactionSynchronizationManager.setActualTransactionActive(false);
  }

  private Notification raised() {
    service.notify(account, Notifier.SUPPORT_REPLY, LocalizedText.of("notification.support-reply.title"),
        LocalizedText.of("notification.support-reply.body"), Map.of(), NOW);
    var stored = ArgumentCaptor.forClass(Notification.class);
    verify(repository).insert(stored.capture());
    return stored.getValue();
  }

  @Test
  void anAccountThatNeverChoseReadsArabic() {
    when(repository.language(account)).thenReturn(Optional.empty());
    assertEquals("خدمة العملاء", raised().title());
  }

  @Test
  void theChosenLanguageIsUsedAndAMissingTextFallsBackToArabic() {
    when(repository.language(account)).thenReturn(Optional.of(Locale.ENGLISH));
    var notification = raised();
    assertEquals("Customer service", notification.title());
    assertEquals("وصلك رد جديد من خدمة العملاء.", notification.body());
  }

  @Test
  void anArgumentThatIsAMessageReadsInTheSameLanguageAndTypedTextIsLeftAlone() {
    var amount = LocalizedText.of("currency.syp", "25,000");
    assertEquals("دفعت 25,000 ل.س ووفّرت 25,000 ل.س.",
        LocalizedText.of("notification.sale.receipt.body.no-points", amount, amount).in(Locale.ENGLISH));
    assertEquals("{0} كما كُتب", LocalizedText.literal("{0} كما كُتب").in(Locale.ENGLISH));
  }
}
