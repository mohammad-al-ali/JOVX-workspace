/**
 * Stored objects that must be removed. A module records a key in the transaction that stops using it, so
 * the removal survives a storage failure, missing storage settings or a stopped process; a scheduled job
 * retries until the object is gone.
 */
@org.springframework.modulith.ApplicationModule(allowedDependencies = {"common"})
package com.jovx.api.mediacleanup;
