package com.jovx.api.notifications.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.notifications.model.NotificationModels.Rules;
import java.math.BigInteger;
import java.time.Duration;
import java.util.*;
import org.junit.jupiter.api.Test;

class NotificationRulesTest {
  @Test
  void retriesBackOffFromThirtySecondsAndDouble() {
    assertEquals(Duration.ofSeconds(30), Rules.backoff(1));
    assertEquals(Duration.ofMinutes(1), Rules.backoff(2));
    assertEquals(Duration.ofMinutes(8), Rules.backoff(5));
  }

  @Test
  void textIsTrimmedAndCutToTheColumn() {
    assertEquals("مرحبا", Rules.clip("  مرحبا ", 10));
    assertEquals(10, Rules.clip("x".repeat(50), 10).length());
    assertEquals("", Rules.clip(null, 10));
  }

  @Test
  void eventMetadataIsASmallFlatObject() {
    assertTrue(Rules.flatMetadata(Map.of()));
    assertTrue(Rules.flatMetadata(
        Map.of("source", "push", "a.b-c_1", true, "position", 3, "at", Long.MAX_VALUE, "text", "مرحبا 😀")));
    assertTrue(Rules.flatMetadata(Map.of("k".repeat(40), "v".repeat(200))));
    var keys = new HashMap<String, Object>();
    for (int i = 0; i < 10; i++) keys.put("k" + i, i);
    assertTrue(Rules.flatMetadata(keys));
    keys.put("k10", 10);
    assertFalse(Rules.flatMetadata(keys));
    for (String key : List.of("", "k".repeat(41), "with space", "مفتاح"))
      assertFalse(Rules.flatMetadata(Map.of(key, 1)), key);
    for (Object value : List.of("v".repeat(201), "a\0b", "a\ud800", "\udc00", 1.5, BigInteger.TWO.pow(70), List.of(),
        Map.of()))
      assertFalse(Rules.flatMetadata(Map.of("k", value)), value.getClass().getSimpleName());
    assertFalse(Rules.flatMetadata(Collections.singletonMap("k", null)));
  }
}
