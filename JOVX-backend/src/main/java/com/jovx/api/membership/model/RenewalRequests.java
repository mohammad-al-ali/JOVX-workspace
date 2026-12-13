package com.jovx.api.membership.model;

import java.time.Instant;
import java.util.UUID;

/** A member's renewal request and its review (V39, owner decisions 2026-12-13). */
public final class RenewalRequests {
  private RenewalRequests() {}

  /** CANCELLED: the membership was deleted while the request waited. */
  public enum RenewalStatus { PENDING, APPROVED, REJECTED, CANCELLED }

  /** Price, currency and duration are the member's plan when they asked. */
  public record RenewalRequest(
      UUID id, UUID clientKey, UUID member, UUID planId, long priceAmount, String currency, int durationMonths,
      Instant previousExpiresAt, RenewalStatus status, Instant requestedAt, UUID reviewedBy, Instant reviewedAt,
      String reviewNote, Instant newExpiresAt) {}
}
