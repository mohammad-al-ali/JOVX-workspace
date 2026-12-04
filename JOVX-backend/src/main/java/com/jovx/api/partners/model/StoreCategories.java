package com.jovx.api.partners.model;

import java.util.*;

/**
 * Store categories managed by administration (owner decisions 2026-12-04): the stored shapes and the pure rules for a
 * name and for a new order. No storage and no clock.
 */
public final class StoreCategories {
  private StoreCategories() {}

  /** The longest category name, in characters, once trimmed. */
  public static final int MAX_NAME = 60;
  /** Gap between two neighbours after a reorder: 10, 20, 30... */
  public static final int ORDER_STEP = 10;

  /** One category as stored. iconKey is null until a picture is uploaded; requestId null when made another way. */
  public record Category(UUID id, String name, int sortOrder, boolean hidden, String iconKey, UUID requestId) {}

  /**
   * A category for administration with its stores: storeCount counts every store whatever its status (a category
   * with any store cannot be deleted); listedStoreCount counts the stores the public stores list shows (active store
   * of an active partner).
   */
  public record CategoryWithCounts(Category category, int storeCount, int listedStoreCount) {}

  /** A visible category of the public list, with how many listed stores it has. */
  public record ListedCategory(UUID id, String name, String iconKey, int storeCount) {}

  /**
   * The name as stored: surrounding blank space removed and inner runs of spaces made one. Null when it is not a
   * single line of 1 to {@code max} characters (line breaks, tabs and other control characters are refused).
   */
  public static String name(String text, int max) {
    if (text == null) return null;
    String stripped = text.strip();
    if (stripped.codePoints().anyMatch(Character::isISOControl)) return null;
    String name = stripped.replaceAll("(?U)\\s+", " ");
    return name.isEmpty() || name.length() > max ? null : name;
  }

  /** True when {@code ids} holds every id of {@code existing} exactly once and nothing else. */
  public static boolean completeOrder(List<UUID> ids, Collection<UUID> existing) {
    if (ids == null || ids.size() != existing.size()) return false;
    var seen = new HashSet<UUID>();
    for (var id : ids) if (id == null || !seen.add(id)) return false;
    return seen.equals(new HashSet<>(existing));
  }

  /** The sort order of the item at {@code index} (from 0) after a reorder. */
  public static int orderAt(int index) {
    return (index + 1) * ORDER_STEP;
  }
}
