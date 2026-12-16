package com.jovx.api.partners.model;

import com.jovx.api.security.api.PhoneNumbers;

/**
 * The partner's own contact phone, the number the member app opens on WhatsApp (owner decision 2026-12-16). It is
 * checked and stored by the security module's one phone rule, so what is stored is always E.164 and can be used
 * for a "wa.me" link as it is. It is never the partner's login phone.
 */
public final class PartnerContactPhone {
  private PartnerContactPhone() {}

  /**
   * Null or blank clears the number (null). Anything else must be a valid number with a country code, or a Syrian
   * number typed without one; the result is E.164 ({@code +9639...}).
   *
   * @throws RuntimeException answering 400 INVALID_PHONE_NUMBER when it is not a valid number
   */
  public static String normalize(String typed) {
    return typed == null || typed.isBlank() ? null : PhoneNumbers.normalize(typed);
  }
}
