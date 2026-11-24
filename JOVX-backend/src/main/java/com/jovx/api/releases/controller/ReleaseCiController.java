package com.jovx.api.releases.controller;

import com.jovx.api.releases.dto.ReleaseDtos.ReleaseView;
import com.jovx.api.releases.model.ReleaseModels.AppKind;
import com.jovx.api.releases.model.ReleaseModels.Platform;
import com.jovx.api.releases.service.ReleaseService;
import io.swagger.v3.oas.annotations.Hidden;
import org.springframework.context.annotation.Profile;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

/**
 * Called by the release pipeline after it uploaded an APK and its manifest. Not part of the
 * apps' contract, so it is left out of the OpenAPI document. There is no user session: the
 * service checks the pipeline's shared secret (RELEASE_CI_TOKEN).
 */
@RestController
@Profile("local-postgres")
@Hidden
public class ReleaseCiController {
  static final String TOKEN_HEADER = "X-Jovx-Release-Token";
  private final ReleaseService releases;

  public ReleaseCiController(ReleaseService releases) {
    this.releases = releases;
  }

  @PostMapping("/api/v1/ci/app-releases/{app}/publish")
  public ResponseEntity<ReleaseView> publishLatest(
      @RequestHeader(name = TOKEN_HEADER, required = false) String token, @PathVariable String app) {
    AppKind kind =
        AppKind.parse(app)
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "UNKNOWN_APP"));
    return ResponseEntity.ok()
        .cacheControl(CacheControl.noStore())
        .body(releases.publishLatestFromCi(token, kind, Platform.ANDROID));
  }
}
