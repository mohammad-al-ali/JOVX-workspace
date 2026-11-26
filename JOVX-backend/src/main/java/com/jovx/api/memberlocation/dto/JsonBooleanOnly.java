package com.jovx.api.memberlocation.dto;

import tools.jackson.core.JsonParser;
import tools.jackson.core.JsonToken;
import tools.jackson.databind.DeserializationContext;
import tools.jackson.databind.ValueDeserializer;

/**
 * Accepts the JSON values {@code true} and {@code false} only. The default coercion also takes
 * {@code "true"} and {@code 1}, which is too loose for a member's consent.
 */
final class JsonBooleanOnly extends ValueDeserializer<Boolean> {
  @Override
  public Boolean deserialize(JsonParser parser, DeserializationContext context) {
    if (parser.hasToken(JsonToken.VALUE_TRUE)) return Boolean.TRUE;
    if (parser.hasToken(JsonToken.VALUE_FALSE)) return Boolean.FALSE;
    return (Boolean) context.handleUnexpectedToken(context.constructType(Boolean.class), parser);
  }
}
