/**
 * The administration's points store (owner decisions 2026-12-18): products defined by administration, one-piece
 * reservations paid in points by the card holder, hand-over by staff who scan the member's code or printed card,
 * automatic expiry that returns the piece (not the points), administration-only cancellation that returns both, and a
 * log of every administrative change.
 */
@org.springframework.modulith.ApplicationModule(allowedDependencies = {
    "common", "security::api", "membership::api", "points::api", "notifications::api", "mediacleanup::api"})
package com.jovx.api.rewards;
