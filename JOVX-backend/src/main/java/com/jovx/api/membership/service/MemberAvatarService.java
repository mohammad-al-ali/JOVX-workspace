package com.jovx.api.membership.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.membership.dto.MembershipDtos.AvatarView;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.ActorAccess;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.*;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The member's own picture. Storage is never called inside a transaction. Every upload gets a new key,
 * and an object is removed only once the database does not point at it, so a failure or a race can at
 * worst leave an unused object behind, never a row pointing at a missing one. A replaced or removed
 * picture is recorded for removal in the transaction that stops using it, and retried until it is gone.
 */
@Service
@Profile("local-postgres")
public class MemberAvatarService {
  /** Successful uploads allowed per member in any {@link #CHANGE_WINDOW}; removals do not reset it. */
  static final int MAX_CHANGES = 10;
  /** Files that could not be processed, allowed per member in the same window (counted in memory). */
  static final int MAX_FAILURES = 10;
  static final Duration CHANGE_WINDOW = Duration.ofHours(24);
  static final String CHANGED = "AVATAR_CHANGED";
  static final String REMOVED = "AVATAR_REMOVED";
  private static final Logger LOG = LoggerFactory.getLogger(MemberAvatarService.class);

  private final MembershipRepository repository;
  private final ActorAccess actors;
  private final ImageStore images;
  private final ImageProcessor processor;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final ObjectDeletions deletions;
  private final AvatarUploadGuard guard = new AvatarUploadGuard();

  public MemberAvatarService(MembershipRepository repository, ActorAccess actors, ImageStore images,
      ImageProcessor processor, @Qualifier("membershipTransactions") TransactionTemplate tx, Clock clock,
      ObjectDeletions deletions) {
    this.deletions = deletions;
    this.repository = repository; this.actors = actors; this.images = images;
    this.processor = processor; this.tx = tx; this.clock = clock;
  }

  /** Stores the picture and makes it the member's current one, replacing any earlier picture. */
  public AvatarView upload(UUID actor, UUID sid, byte[] upload) {
    if (!images.configured()) throw fail(Kind.UNAVAILABLE, "IMAGE_STORAGE_NOT_CONFIGURED");
    if (!guard.tryStart(actor)) throw fail(Kind.CONFLICT, "AVATAR_UPLOAD_IN_PROGRESS");
    try {
      return replace(actor, sid, upload);
    } finally {
      guard.finish(actor);
    }
  }

  private AvatarView replace(UUID actor, UUID sid, byte[] upload) {
    // Refuse before spending CPU or storage; checked again under the row lock when recording.
    tx.executeWithoutResult(s -> {
      lockMember(actor, sid);
      Instant now = clock.instant();
      requireChangeAllowed(actor, now);
      if (guard.failuresSince(actor, now.minus(CHANGE_WINDOW)) >= MAX_FAILURES)
        throw fail(Kind.CONFLICT, "AVATAR_CHANGE_LIMIT");
    });
    ImageProcessor.Processed processed = process(actor, upload);
    String key = "avatars/" + actor + "/" + UUID.randomUUID() + ".jpg";
    try {
      images.put(key, processed.bytes(), processed.contentType());
    } catch (RuntimeException e) {
      LOG.warn("Avatar upload to image storage failed", e);
      deletions.deleteNow(key); // a timed-out upload may still have created the object
      throw fail(Kind.UPSTREAM_FAILED, "IMAGE_STORAGE_FAILED");
    }
    Optional<String> previous;
    try {
      previous = tx.execute(s -> {
        lockMember(actor, sid);
        Instant now = clock.instant();
        requireChangeAllowed(actor, now);
        var old = Optional.ofNullable(repository.avatarKey(actor));
        repository.updateAvatarKey(actor, key);
        repository.event(actor, actor, CHANGED, now);
        old.ifPresent(replaced -> deletions.schedule(replaced, now));
        return old;
      });
    } catch (RuntimeException e) {
      discardUnlessRecorded(actor, key);
      throw e;
    }
    previous.ifPresent(deletions::deleteNow);
    return new AvatarView(images.publicUrl(key));
  }

  /** Empty for any key the local store does not hold; the store itself rejects unsafe keys. */
  public Optional<byte[]> localImage(String key) {
    return images.read(key);
  }

  /** Idempotent: without a picture nothing changes and nothing is recorded. */
  public void delete(UUID actor, UUID sid) {
    Optional<String> removed = tx.execute(s -> {
      lockMember(actor, sid);
      var old = Optional.ofNullable(repository.avatarKey(actor));
      if (old.isPresent()) {
        Instant now = clock.instant();
        repository.updateAvatarKey(actor, null);
        repository.event(actor, actor, REMOVED, now);
        deletions.schedule(old.get(), now);
      }
      return old;
    });
    removed.ifPresent(deletions::deleteNow);
  }

  /** The row lock orders concurrent changes, so each one sees the key it really replaces. */
  private void lockMember(UUID actor, UUID sid) {
    actors.requireRole(actor, sid, "MEMBER");
    repository.memberForUpdate(actor).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
  }

  private void requireChangeAllowed(UUID actor, Instant now) {
    if (repository.eventsSince(actor, CHANGED, now.minus(CHANGE_WINDOW)) >= MAX_CHANGES)
      throw fail(Kind.CONFLICT, "AVATAR_CHANGE_LIMIT");
  }

  private ImageProcessor.Processed process(UUID actor, byte[] upload) {
    try {
      return processor.process(upload);
    } catch (ImageProcessor.Rejected e) {
      // A busy server is not the member's fault.
      if (e.failure() != ImageProcessor.Failure.BUSY) guard.recordFailure(actor, clock.instant());
      throw switch (e.failure()) {
        case TOO_LARGE -> fail(Kind.INVALID, "IMAGE_TOO_LARGE");
        case UNSUPPORTED -> fail(Kind.INVALID, "IMAGE_TYPE_NOT_ALLOWED");
        case UNREADABLE -> fail(Kind.INVALID, "IMAGE_UNREADABLE");
        case BUSY -> fail(Kind.UNAVAILABLE, "IMAGE_PROCESSING_BUSY");
      };
    }
  }

  /**
   * A failed commit does not prove the row was not written. The object goes only when a fresh locked
   * read shows another key; if that read fails too, an unused object is the safer outcome.
   */
  private void discardUnlessRecorded(UUID actor, String key) {
    try {
      boolean recorded = Boolean.TRUE.equals(tx.execute(s -> {
        repository.memberForUpdate(actor);
        return key.equals(repository.avatarKey(actor));
      }));
      if (!recorded) deletions.deleteNow(key);
    } catch (RuntimeException e) {
      LOG.warn("Could not verify a failed avatar change; keeping object {}", key, e);
    }
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
