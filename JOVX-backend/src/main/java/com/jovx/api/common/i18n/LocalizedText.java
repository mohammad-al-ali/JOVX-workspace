package com.jovx.api.common.i18n;

import java.util.Arrays;
import java.util.List;
import java.util.Locale;
import org.springframework.context.support.ResourceBundleMessageSource;

/**
 * Words the server writes for a person, before the person's language is known: an English key of
 * {@code messages.properties} with its values, or text someone typed. An argument may itself be a message.
 * Numbers, amounts and dates are formatted by the caller: they are placed as given.
 */
public record LocalizedText(String key, List<Object> args) {
  /** For an account whose language is unknown. */
  public static final Locale DEFAULT_LANGUAGE = Locale.forLanguageTag("ar");
  private static final ResourceBundleMessageSource SOURCE = source();

  public static LocalizedText of(String key, Object... args) {
    return new LocalizedText(key, Arrays.asList(args));
  }

  /** Text a person wrote (a title, a name): it reads the same in every language. */
  public static LocalizedText literal(String text) {
    return new LocalizedText(null, Arrays.asList(text));
  }

  public String in(Locale language) {
    if (key == null) return (String) args.getFirst();
    Object[] values = args.stream()
        .map(value -> value instanceof LocalizedText message ? message.in(language) : String.valueOf(value))
        .toArray();
    return SOURCE.getMessage(key, values, language);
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
