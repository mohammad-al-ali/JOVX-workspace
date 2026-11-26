/**
 * The member's saved location: the latest position a member chose to share, and administration's
 * aggregated counts per coarse area. Coordinates are personal data: they are never logged, audited or
 * put in an error, no history is kept, and account deletion erases them.
 */
@org.springframework.modulith.ApplicationModule(allowedDependencies = {"common", "security::api", "membership::api"})
package com.jovx.api.memberlocation;
