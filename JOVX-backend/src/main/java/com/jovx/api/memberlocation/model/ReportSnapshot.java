package com.jovx.api.memberlocation.model;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;

/**
 * The report of one Damascus day, exactly as published. One is taken per day, so repeated requests cannot
 * watch the counts change as members save, remove or are added.
 */
public record ReportSnapshot(LocalDate day, Instant generatedAt, LocationAggregate aggregate) {
  public static final ZoneId DAMASCUS = ZoneId.of("Asia/Damascus");

  public static LocalDate dayOf(Instant at) {
    return LocalDate.ofInstant(at, DAMASCUS);
  }
}
