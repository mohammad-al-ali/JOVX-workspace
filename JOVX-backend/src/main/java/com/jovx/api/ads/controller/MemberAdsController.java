package com.jovx.api.ads.controller;

import com.jovx.api.ads.dto.AdDtos.PublicAdList;
import com.jovx.api.ads.service.PublicAdsService;
import io.swagger.v3.oas.annotations.Operation;
import org.springframework.context.annotation.Profile;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/** Ads that depend on who is signed in: the place of the points page and the points store (owner, 2026-12-27). */
@RestController
@Profile("local-postgres")
public class MemberAdsController {
  private final PublicAdsService ads;

  public MemberAdsController(PublicAdsService ads) {
    this.ads = ads;
  }

  @GetMapping("/api/v1/member/ads/points")
  @PreAuthorize("hasRole('MEMBER') or hasRole('FAMILY_MEMBER')")
  @Operation(operationId = "memberPointsAds", summary = "Ads of the points page and the points store",
      description = "The ads of POINTS_TOP, chosen and ordered as GET /api/v1/public/ads does it. items is empty when"
          + " the place is switched off, has no campaign in force, or administration shows it only to the other kind of"
          + " account (card holders or family members). Views and clicks are reported to POST /api/v1/public/ads/events.")
  public PublicAdList memberPointsAds(JwtAuthenticationToken actor) {
    return ads.pointsAds(actor.getAuthorities().stream().anyMatch(a -> "ROLE_FAMILY_MEMBER".equals(a.getAuthority())));
  }
}
