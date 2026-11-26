package com.jovx.api.memberlocation.service;

import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.memberlocation.dto.LocationDtos.MemberLocationReportView;
import com.jovx.api.memberlocation.model.LocationAggregate;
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
 * {@code member.location.report}. It takes no filter, so no request can narrow the counts to a person.
 */
@Service
@Profile("local-postgres")
public class LocationReportService {
  static final String PERMISSION = "member.location.report";

  private final MemberLocationRepository repository;
  private final AdministrationAccess access;
  private final MemberRecords members;
  private final TransactionTemplate tx;
  private final Clock clock;

  public LocationReportService(MemberLocationRepository repository, AdministrationAccess access, MemberRecords members,
      @Qualifier("memberLocationTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.access = access; this.members = members; this.tx = tx; this.clock = clock;
  }

  /** Counts current members only: an active account with a running membership term, not deleted. */
  public MemberLocationReportView report(UUID actor, UUID sid) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      Instant now = clock.instant().truncatedTo(ChronoUnit.MICROS);
      var areas = repository.areas();
      areas.keySet().retainAll(members.currentAccounts(now));
      return MemberLocationReportView.of(LocationAggregate.of(areas.values()), now);
    });
  }
}
