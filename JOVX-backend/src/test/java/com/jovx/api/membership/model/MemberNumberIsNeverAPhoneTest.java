package com.jovx.api.membership.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.membership.model.MembershipModels.Terms;
import com.jovx.api.security.api.PhoneNumbers;
import java.util.List;
import org.junit.jupiter.api.Test;

/**
 * Sign-in tries the identifier as a phone first and hands it to the member number only when it is not one.
 * Since the phone rule accepts local Syrian forms (owner decision 2026-12-14), no text the member-number
 * reader accepts may also be a valid phone, or that member could no longer sign in with the number.
 */
class MemberNumberIsNeverAPhoneTest {
  private static final List<String> MEMBER_NUMBERS = List.of(
      "JVX-000042", "  jvx 42 ", "Jvx000042", "JVX-٠٠٠٠٤٢", "jvx-1234567", "JVX 999852741", "jvx-999852741", "JVX-0999852741",
      "JVX-963999852741", "jvx963999852741", "JVX-۰۰۰۰۴۲", "JVX\u00a042", "JVX-1", "JVX-123456789012345");

  @Test
  void everyAcceptedMemberNumberFormIsRefusedAsAPhone() {
    for (String typed : MEMBER_NUMBERS) {
      assertNotNull(Terms.typedMemberNumber(typed), typed + " should be a member number");
      assertThrows(IllegalArgumentException.class, () -> PhoneNumbers.normalize(typed), typed + " must not also be a phone");
    }
  }

  /** The member number needs the JVX letters and a phone allows none, so no input can be both. */
  @Test
  void noInputIsBothAValidSyrianPhoneAndAMemberNumber() {
    for (String phone : List.of("0999852741", "999852741", "963999852741", "+963999852741", "00963999852741", "0112345678")) {
      assertNotNull(PhoneNumbers.normalize(phone));
      assertNull(Terms.typedMemberNumber(phone), phone + " must not be a member number");
    }
  }
}
