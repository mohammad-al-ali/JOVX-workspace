package com.jovx.api.common.i18n;

import org.mockito.ArgumentMatchers;

/** For tests of who is told what: a message as an account without a chosen language reads it. */
public final class TestTexts {
  private TestTexts() {}

  public static String arabic(LocalizedText text) {
    return text.in(LocalizedText.DEFAULT_LANGUAGE);
  }

  /** A Mockito matcher: the message reads exactly this. */
  public static LocalizedText reading(String expected) {
    return ArgumentMatchers.argThat(text -> text != null && arabic(text).equals(expected));
  }

  /** A Mockito matcher: the message has this in it. */
  public static LocalizedText containing(String part) {
    return ArgumentMatchers.argThat(text -> text != null && arabic(text).contains(part));
  }
}
