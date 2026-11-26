package com.jovx.api.memberlocation.model;

import java.math.BigDecimal;
import java.util.*;

/**
 * Counts of members per area, safe to publish. An area is a grid square of 0.1 degree on each side: about
 * 11 km north to south and 9 km east to west at Syria's latitude, which tells towns and city districts
 * apart without pointing at a street or a building. The grid is fixed, so nobody can move or shrink an area
 * to single a person out.
 *
 * <p>An area with fewer than {@value #MINIMUM} members is not listed. Every published count, the total of
 * the unlisted areas included, is rounded down to a multiple of {@value #GRANULARITY}, and no exact overall
 * total is published, so subtracting the numbers of a report from each other yields no exact remainder.
 */
public record LocationAggregate(List<AreaCount> areas, int suppressedMembers) {
  public static final BigDecimal CELL_DEGREES = new BigDecimal("0.1");
  public static final int MINIMUM = 5;
  public static final int GRANULARITY = 5;

  /** The grid square by the index of its south and west edges, in steps of {@link #CELL_DEGREES}. */
  public record Area(int latitudeIndex, int longitudeIndex) implements Comparable<Area> {
    public BigDecimal southLatitude() {
      return CELL_DEGREES.multiply(BigDecimal.valueOf(latitudeIndex));
    }

    public BigDecimal westLongitude() {
      return CELL_DEGREES.multiply(BigDecimal.valueOf(longitudeIndex));
    }

    public int compareTo(Area other) {
      int north = Integer.compare(latitudeIndex, other.latitudeIndex);
      return north != 0 ? north : Integer.compare(longitudeIndex, other.longitudeIndex);
    }

    /** One member's area is personal too. */
    @Override
    public String toString() {
      return "Area[redacted]";
    }
  }

  /** {@code members} is already rounded down. */
  public record AreaCount(Area area, int members) {}

  /** One entry per counted member, naming the area they are in. Areas come out south to north. */
  public static LocationAggregate of(Collection<Area> members) {
    var counts = new TreeMap<Area, Integer>();
    for (var area : members) counts.merge(area, 1, Integer::sum);
    var published = new ArrayList<AreaCount>();
    int suppressed = 0;
    for (var entry : counts.entrySet()) {
      if (entry.getValue() < MINIMUM) suppressed += entry.getValue();
      else published.add(new AreaCount(entry.getKey(), roundedDown(entry.getValue())));
    }
    return new LocationAggregate(List.copyOf(published), roundedDown(suppressed));
  }

  private static int roundedDown(int count) {
    return count - count % GRANULARITY;
  }
}
