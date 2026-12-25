package com.jovx.api.ads.controller;

import com.jovx.api.ads.dto.PointsBannerDtos.MemberPointsBanner;
import com.jovx.api.ads.service.PointsBannerService;
import io.swagger.v3.oas.annotations.Operation;
import org.springframework.context.annotation.Profile;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/** The promo banner of the points page and the points store page, for card holders and family members (owner decisions 2026-12-20). */
@RestController
@Profile("local-postgres")
public class MemberPointsBannerController {
  private final PointsBannerService banner;

  public MemberPointsBannerController(PointsBannerService banner) {
    this.banner = banner;
  }

  @GetMapping("/api/v1/member/points-banner")
  @PreAuthorize("hasRole('MEMBER') or hasRole('FAMILY_MEMBER')")
  @Operation(operationId = "memberPointsBanner", summary = "The promo banner of the points page and the points store",
      description = "One banner for both pages, written by administration: title (up to 60 characters), one line of"
          + " text (up to 140) and an optional image (imageUrl null when it has none; the picture is public and"
          + " cacheable, its address changes whenever the picture changes). visible is false, with title, text and imageUrl null,"
          + " when administration has not written it, has switched it off, or shows it only to the other kind of account"
          + " (card holders or family members): the app then hides the place. There is no"
          + " link; family members get the app's own fixed WhatsApp button.")
  public MemberPointsBanner memberPointsBanner(JwtAuthenticationToken actor) {
    return banner.forMembers(actor.getAuthorities().stream().anyMatch(a -> "ROLE_FAMILY_MEMBER".equals(a.getAuthority())));
  }
}
