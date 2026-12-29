package com.jovx.api.common.i18n;

import java.util.Arrays;
import java.util.Locale;
import org.springframework.context.support.ResourceBundleMessageSource;

/**
 * The words the server writes for people (notification titles and bodies), by English key, from
 * {@code messages.properties}. Numbers, amounts and dates are formatted by the caller: they are placed as given.
 */
public final class Texts {
  /** Arabic until the server knows each recipient's language. */
  private static final Locale LANGUAGE = Locale.forLanguageTag("ar");
  private static final ResourceBundleMessageSource SOURCE = source();

  private Texts() {}

  public static String of(String key, Object... args) {
    return SOURCE.getMessage(key, Arrays.stream(args).map(String::valueOf).toArray(), LANGUAGE);
  }

  private static ResourceBundleMessageSource source() {
    var source = new ResourceBundleMessageSource();
    source.setBasename("messages");
    source.setDefaultEncoding("UTF-8");
    // A language without a file falls back to messages.properties, never to the server machine's language.
    source.setFallbackToSystemLocale(false);
    return source;
  }
}
