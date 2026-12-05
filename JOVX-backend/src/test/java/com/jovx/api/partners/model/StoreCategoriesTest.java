package com.jovx.api.partners.model;

import static org.junit.jupiter.api.Assertions.*;

import java.util.*;
import org.junit.jupiter.api.Test;

class StoreCategoriesTest {
  @Test
  void aNameIsOneTrimmedLineOfOneToSixtyCharacters() {
    assertEquals("مطاعم", StoreCategories.name("  مطاعم  ", 60));
    assertEquals("مطاعم شعبية", StoreCategories.name("مطاعم    شعبية", 60), "inner spaces become one");
    assertEquals("x".repeat(60), StoreCategories.name(" " + "x".repeat(60) + " ", 60));
    assertNull(StoreCategories.name("x".repeat(61), 60));
    assertNull(StoreCategories.name("   ", 60));
    assertNull(StoreCategories.name("", 60));
    assertNull(StoreCategories.name(null, 60));
    assertNull(StoreCategories.name("سطر\nثان", 60), "one line only");
    assertNull(StoreCategories.name("a\tb", 60));
    assertNull(StoreCategories.name("a\u0000b", 60));
  }

  @Test
  void anOrderNamesEveryCategoryExactlyOnce() {
    var a = UUID.randomUUID();
    var b = UUID.randomUUID();
    var c = UUID.randomUUID();
    var all = Set.of(a, b, c);
    assertTrue(StoreCategories.completeOrder(List.of(c, a, b), all));
    assertFalse(StoreCategories.completeOrder(List.of(c, a), all), "missing");
    assertFalse(StoreCategories.completeOrder(List.of(c, a, a), all), "repeated");
    assertFalse(StoreCategories.completeOrder(List.of(c, a, b, UUID.randomUUID()), all), "unknown");
    assertFalse(StoreCategories.completeOrder(List.of(c, a, UUID.randomUUID()), all), "unknown instead of one");
    assertFalse(StoreCategories.completeOrder(Arrays.asList(c, a, null), all));
    assertFalse(StoreCategories.completeOrder(null, all));
    assertTrue(StoreCategories.completeOrder(List.of(), Set.of()), "nothing to order");
    assertEquals(List.of(10, 20, 30), List.of(StoreCategories.orderAt(0), StoreCategories.orderAt(1),
        StoreCategories.orderAt(2)));
  }
}
