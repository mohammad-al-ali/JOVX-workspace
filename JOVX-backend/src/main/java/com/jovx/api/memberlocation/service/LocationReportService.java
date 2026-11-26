package com.jovx.api.memberlocation.service;

import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.memberlocation.dto.LocationDtos.MemberLocationReportView;
import com.jovx.api.memberlocation.model.LocationAggregate;
import com.jovx.api.memberlocation.model.ReportSnapshot;
import com.jovx.api.memberlocation.repository.LocationReportRepository;
import com.jovx.api.memberlocation.repository.MemberLocationRepository;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.Clock;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Administration's only view of saved positions: SUPER_ADMIN, or ADMIN with
 * {@code member.location.report}. It takes no filter, so no request can narrow the counts to a person, and it
 * answers the same snapshot all day.
 *
 * <p>Residual risk: someone who can also create members ({@code member.manage}) could add card holders to one
 * square until it is listed and infer where one other member is. The two permissions should not be held
 * together.
 */
@Service
@Profile("local-postgres")
public class LocationReportService {
  static final String PERMISSION = "member.location.report";

  private final MemberLocationRepository locations;
  private final LocationReportRepository reports;
  private final AdministrationAccess access;
  private final MemberRecords members;
  private final TransactionTemplate tx;
  private final Clock clock;

  public LocationReportService(MemberLocationRepository locations, LocationReportRepository reports,
      AdministrationAccess access, MemberRecords members,
      @Qualifier("memberLocationTransactions") TransactionTemplate tx, Clock clock) {
    this.locations = locations; this.reports = reports; this.access = access; this.members = members; this.tx = tx;
    this.clock = clock;
  }

  /** Today's report in Damascus, taken now if there is none yet. Simultaneous first requests take one. */
  public MemberLocationReportView report(UUID actor, UUID sid) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      reports.lock();
      // Read after the lock: whoever held it before has committed, and the day cannot run backwards.
      Instant now = clock.instant().truncatedTo(ChronoUnit.MICROS);
      var today = ReportSnapshot.dayOf(now);
      var latest = reports.latest().filter(r -> !r.day().isBefore(today));
      if (latest.isPresent()) return MemberLocationReportView.of(latest.get());
      var areas = locations.areas();
      areas.keySet().retainAll(members.currentCardHolders(now));
      var taken = new ReportSnapshot(today, now, LocationAggregate.of(areas.values()));
      reports.replace(taken);
      return MemberLocationReportView.of(taken);
    });
  }
}
