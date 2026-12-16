package com.jovx.api.notifications.service;

import com.jovx.api.notifications.repository.NotificationRepository;
import com.jovx.api.security.api.SignInListener;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

/**
 * One phone per account: a sign-in ends the earlier sessions, so the phones they ran on (possibly lost) get no
 * more pushes. The phone signing in registers its token right after.
 */
@Component
@Profile("local-postgres")
class SignedOutDevices implements SignInListener {
  private final NotificationRepository repository;

  SignedOutDevices(NotificationRepository repository) {
    this.repository = repository;
  }

  @Override
  public void signedIn(UUID accountId) {
    repository.deleteTokens(accountId);
  }
}
