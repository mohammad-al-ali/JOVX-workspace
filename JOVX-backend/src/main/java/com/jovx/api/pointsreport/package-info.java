/**
 * Where every point of the system is now, for the administration: partner wallets, members' balances and points
 * paid for rewards not handed over yet, split into active and frozen (owner decision 2026-12-25). Read only; it owns no table.
 */
@org.springframework.modulith.ApplicationModule(allowedDependencies = {
    "security::api", "partners::api", "wallets::api", "points::api", "rewards::api", "membership::api"})
package com.jovx.api.pointsreport;
