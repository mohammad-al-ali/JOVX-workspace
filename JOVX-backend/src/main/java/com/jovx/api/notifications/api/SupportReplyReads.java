package com.jovx.api.notifications.api;

import java.time.Instant;
import java.util.UUID;

/**
 * Keeps a member's inbox in step with a support conversation they have seen. The caller owns the
 * transaction, so the messages and their notifications are marked together.
 */
public interface SupportReplyReads {
  /**
   * Marks the account's unread {@link Notifier#SUPPORT_REPLY} notifications about the ticket as read.
   *
   * @param upTo only those raised no later than this instant, which for a reply is the instant its message
   *     was written; null marks all of them
   */
  void markSupportRepliesRead(UUID account, UUID ticket, Instant upTo, Instant now);
}
