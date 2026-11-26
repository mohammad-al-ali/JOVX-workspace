package com.jovx.api.memberlocation.controller;

import com.jovx.api.memberlocation.dto.LocationDtos.MemberLocationReportView;
import com.jovx.api.memberlocation.service.LocationReportService;
import io.swagger.v3.oas.annotations.Operation;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('member.location.report')")
public class AdminLocationReportController {
  private final LocationReportService reports;

  public AdminLocationReportController(LocationReportService reports) {
    this.reports = reports;
  }

  @GetMapping("/api/v1/admin/reports/member-locations")
  @Operation(summary = "Count members per area of their saved location",
      description = "A snapshot taken by the first request of each Damascus day; later requests that day answer the"
          + " same one, and generatedAt says when it was taken. Fixed grid squares of 0.1 degree, listed south to"
          + " north, for members with an active account, a running membership and an assigned card that is not"
          + " suspended. Squares with fewer than 5 members are not listed. All counts are rounded down to a multiple"
          + " of 5, including suppressedMemberCount for the unlisted squares together. There are no filters and no"
          + " member is identified. Do not give this permission to someone who also holds member.manage.")
  public MemberLocationReportView readMemberLocationReport(JwtAuthenticationToken a) {
    return reports.report(UUID.fromString(a.getName()), UUID.fromString(a.getToken().getClaimAsString("sid")));
  }
}
