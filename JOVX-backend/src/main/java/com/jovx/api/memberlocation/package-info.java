/**
 * The member's saved location: the latest position a member chose to share, and administration's daily
 * counts per coarse area. Coordinates are personal data: no response returns them, the code does not log,
 * audit or put them in an error, no history is kept, and account deletion erases them.
 */
@org.springframework.modulith.ApplicationModule(allowedDependencies = {"common", "security::api", "membership::api"})
package com.jovx.api.memberlocation;
