package com.jovx.api.memberlocation.service;

import static com.jovx.api.memberlocation.model.LocationModels.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.memberlocation.dto.LocationDtos.*;
import com.jovx.api.memberlocation.repository.MemberLocationRepository;
import com.jovx.api.security.api.ActionLimits;
import com.jovx.api.security.api.ActorAccess;
import java.time.Clock;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The signed-in member's own saved position. Nothing here logs or audits it.
 *
 * <p>Lock order of every write: the member's deletion lock, the account (the session re-check, which also
 * puts one member's writes in order), the save limit, the row. A deletion takes the first two in that order.
 */
@Service
@Profile("local-postgres")
public class MemberLocationService {
  private static final String ROLE = "MEMBER";

  private final MemberLocationRepository repository;
  private final ActorAccess actors;
  private final MemberRecords members;
  private final ActionLimits limits;
  private final TransactionTemplate tx;
  private final Clock clock;

  public MemberLocationService(MemberLocationRepository repository, ActorAccess actors, MemberRecords members,
      ActionLimits limits, @Qualifier("memberLocationTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.actors = actors; this.members = members; this.limits = limits;
    this.tx = tx; this.clock = clock;
  }

  public MemberLocationView read(UUID actor, UUID sid) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, ROLE);
      return new MemberLocationView(repository.find(actor).map(SavedLocationView::of).orElse(null));
    });
  }

  /**
   * Replaces the stored position. A capture that is not newer than the stored one (a retry, or a delayed
   * earlier request) changes nothing, counts against no limit and returns what is stored.
   */
  public SavedLocationView save(UUID actor, UUID sid, SaveLocationRequest request) {
    requireConsentAndRanges(request);
    Instant captured = request.capturedAt().truncatedTo(ChronoUnit.MICROS);
    return tx.execute(s -> {
      requireWriter(actor, sid);
      var stored = repository.find(actor);
      if (stored.isPresent() && !captured.isAfter(stored.get().capturedAt())) return SavedLocationView.of(stored.get());
      Instant now = clock.instant().truncatedTo(ChronoUnit.MICROS);
      if (captured.isBefore(now.minus(MAX_CAPTURE_AGE))) throw invalid("LOCATION_CAPTURE_STALE");
      if (captured.isAfter(now.plus(MAX_CLOCK_SKEW))) throw invalid("LOCATION_CAPTURE_IN_FUTURE");
      long retry = limits.reserve("member-location:" + actor, MAX_SAVES, SAVE_WINDOW);
      if (retry > 0) throw DomainException.rateLimited("RATE_LIMITED", retry);
      var location = Location.measured(actor, request.latitude(), request.longitude(), request.accuracyMeters(),
          captured, now);
      repository.saveIfNewer(location);
      return SavedLocationView.of(location);
    });
  }

  /** Withdrawing consent removes the position. Removing what is not there succeeds. */
  public void delete(UUID actor, UUID sid) {
    tx.executeWithoutResult(s -> {
      requireWriter(actor, sid);
      repository.delete(actor);
    });
  }

  private void requireWriter(UUID actor, UUID sid) {
    // Held before the account row that the session check locks. A deleted account then fails that check.
    boolean member = members.hold(actor);
    actors.requireRole(actor, sid, ROLE);
    if (!member) throw new DomainException(Kind.NOT_FOUND, "MEMBER_NOT_FOUND");
  }

  private static void requireConsentAndRanges(SaveLocationRequest r) {
    if (!Boolean.TRUE.equals(r.consent())) throw invalid("LOCATION_CONSENT_REQUIRED");
    if (!within(r.latitude(), 90) || !within(r.longitude(), 180)) throw invalid("LOCATION_COORDINATES_INVALID");
    // NaN compares false with everything, so it is refused here too.
    boolean usable = r.accuracyMeters() > 0 && r.accuracyMeters() <= MAX_ACCURACY_METERS;
    if (!usable) throw invalid("LOCATION_ACCURACY_INVALID");
  }

  /** False for NaN and the infinities as well. */
  private static boolean within(double degrees, double limit) {
    return Math.abs(degrees) <= limit;
  }

  private static DomainException invalid(String code) {
    return new DomainException(Kind.INVALID, code);
  }
}
