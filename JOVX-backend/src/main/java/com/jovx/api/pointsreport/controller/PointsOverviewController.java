package com.jovx.api.pointsreport.controller;

import com.jovx.api.pointsreport.dto.PointsOverviewDtos.PointsOverview;
import com.jovx.api.pointsreport.service.PointsOverviewService;
import io.swagger.v3.oas.annotations.Operation;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@Profile("local-postgres")
public class PointsOverviewController {
  private final PointsOverviewService overview;

  public PointsOverviewController(PointsOverviewService overview) {
    this.overview = overview;
  }

  @GetMapping("/api/v1/admin/points/overview")
  @PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('wallet.manage')")
  @Operation(summary = "Every point the system holds now: active and frozen, per partner and member")
  public PointsOverview pointsOverview(JwtAuthenticationToken a) {
    return overview.overview(UUID.fromString(a.getName()), UUID.fromString(a.getToken().getClaimAsString("sid")));
  }
}
