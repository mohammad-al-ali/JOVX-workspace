/**
 * Account deletion: the member's request, administration's manual processing and the completion that
 * has every owning module erase its own data in one transaction.
 */
@org.springframework.modulith.ApplicationModule(allowedDependencies = {
    "common", "security::api", "membership::api", "points::api", "notifications::api", "sales::api",
    "support::api", "memberlocation::api", "ratings::api", "catalog::api", "partners::api", "rewards::api"})
package com.jovx.api.accountdeletion;
