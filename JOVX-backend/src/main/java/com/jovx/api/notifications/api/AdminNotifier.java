package com.jovx.api.notifications.api;

import com.jovx.api.common.i18n.LocalizedText;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;

/**
 * Tells each member of the administration who can use a permission about an event.
 *
 * <p>The notices are written AFTER the caller's transaction commits, each in a transaction of its own, and a
 * failure is logged, never thrown. An administrator's session check locks the administrator's account row, so a
 * notice written inside a member's transaction can deadlock with an administrator's own action, and a failing
 * notice must never undo the ticket, request or registration it is about.
 */
public interface AdminNotifier {
  /** @param except an account that must not hear about its own action, or null */
  void toHolders(String permission, UUID except, String kind, LocalizedText title, LocalizedText body, Map<String, String> data,
      Instant now);
}
