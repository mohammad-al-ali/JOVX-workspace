package com.jovx.api.membership.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Size;

public final class RenewalContactDtos {
  private RenewalContactDtos() {}

  /** The WhatsApp number of the staff member who renews memberships, in E.164; null while none is set. */
  public record RenewalContactView(@Schema(types = {"string", "null"}) String whatsappPhone) {}

  /** Null or blank clears the number (the member app then hides the renewal button). */
  public record RenewalContactRequest(
      @Schema(types = {"string", "null"},
          description = "With a country code (+ or 00), or a Syrian number without one; null or blank clears it")
          @Size(max = 64) String whatsappPhone) {}
}
