package com.jovx.api;

import static org.junit.jupiter.api.Assertions.*;

import java.util.*;
import java.util.regex.Pattern;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.Resource;
import org.springframework.core.io.support.PathMatchingResourcePatternResolver;

/**
 * Needs no database. What the migrations do is tested by running them (the PostgreSQL-gated tests); Flyway itself
 * would accept a gap in the numbers, so that one is checked here.
 */
class MigrationGuardTest {
  private static final Pattern NAME = Pattern.compile("V(\\d+)__.+\\.sql");

  private static List<Resource> migrations() throws Exception {
    return List.of(new PathMatchingResourcePatternResolver().getResources("classpath:db/postgresql/V*.sql"));
  }

  @Test
  void migrationNumbersAreConsecutiveFromOne() throws Exception {
    var numbers = new TreeSet<Integer>();
    for (var resource : migrations()) {
      var match = NAME.matcher(Objects.requireNonNull(resource.getFilename()));
      assertTrue(match.matches(), "Not a Vn__name.sql migration: " + resource.getFilename());
      assertTrue(numbers.add(Integer.parseInt(match.group(1))), "Two migrations share a number: " + resource.getFilename());
    }
    for (int n = 1; n <= numbers.last(); n++) assertTrue(numbers.contains(n), "Migration V" + n + " is missing");
  }
}
