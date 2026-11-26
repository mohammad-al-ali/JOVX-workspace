package com.jovx.api.memberlocation.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.memberlocation.model.LocationAggregate.Area;
import java.math.BigDecimal;
import java.util.*;
import org.junit.jupiter.api.Test;

class LocationAggregateTest {
  private static final Area DAMASCUS = new Area(335, 362);
  private static final Area ALEPPO = new Area(362, 371);
  private static final Area SOUTH_WEST = new Area(-1, -2);

  private static List<Area> members(Area area, int count, Object... areaThenCount) {
    var all = new ArrayList<Area>(Collections.nCopies(count, area));
    for (int i = 0; i < areaThenCount.length; i += 2)
      all.addAll(Collections.nCopies((Integer) areaThenCount[i + 1], (Area) areaThenCount[i]));
    return all;
  }

  @Test
  void anAreaBelowFiveMembersIsNotListed() {
    var report = LocationAggregate.of(members(DAMASCUS, 5, ALEPPO, 4));

    assertEquals(List.of(new LocationAggregate.AreaCount(DAMASCUS, 5)), report.areas());
    assertEquals(0, report.suppressedMembers(), "four suppressed members are not counted out loud");
  }

  @Test
  void everyPublishedNumberIsRoundedDownToAMultipleOfFive() {
    var report = LocationAggregate.of(
        members(DAMASCUS, 14, ALEPPO, 4, SOUTH_WEST, 3, new Area(0, 0), 4));

    assertEquals(List.of(new LocationAggregate.AreaCount(DAMASCUS, 10)), report.areas());
    assertEquals(10, report.suppressedMembers(), "eleven in three small areas");
  }

  /** One more member changes a published number only when it completes a group of five. */
  @Test
  void oneMoreMemberUsuallyChangesNothing() {
    for (int count = 5; count < 9; count++)
      assertEquals(LocationAggregate.of(members(DAMASCUS, count, ALEPPO, 1)),
          LocationAggregate.of(members(DAMASCUS, count + 1, ALEPPO, 2)));
  }

  @Test
  void areasAreOrderedByPlaceNotBySizeAndNamedByTheirSouthWestCorner() {
    var report = LocationAggregate.of(members(ALEPPO, 20, DAMASCUS, 5, SOUTH_WEST, 5));

    assertEquals(List.of(SOUTH_WEST, DAMASCUS, ALEPPO),
        report.areas().stream().map(LocationAggregate.AreaCount::area).toList());
    assertEquals(0, new BigDecimal("33.5").compareTo(DAMASCUS.southLatitude()));
    assertEquals(0, new BigDecimal("36.2").compareTo(DAMASCUS.westLongitude()));
    assertEquals(0, new BigDecimal("-0.2").compareTo(SOUTH_WEST.westLongitude()));
  }

  @Test
  void nobodyGivesAnEmptyReport() {
    var report = LocationAggregate.of(List.of());
    assertTrue(report.areas().isEmpty());
    assertEquals(0, report.suppressedMembers());
  }
}
