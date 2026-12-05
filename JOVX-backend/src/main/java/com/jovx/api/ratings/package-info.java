/**
 * Partner ratings: members and family accounts give a partner 1 to 5 stars with a reason from an administration-managed
 * list, the public and the partner read them, administration hides and restores them. A rating carries the rater's
 * name and is erased with the rater's account.
 */
@org.springframework.modulith.ApplicationModule(allowedDependencies = {
    "common", "security::api", "partners::api", "notifications::api"})
package com.jovx.api.ratings;
