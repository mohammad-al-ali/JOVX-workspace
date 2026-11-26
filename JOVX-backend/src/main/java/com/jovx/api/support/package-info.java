/**
 * Support tickets: a member's conversations with customer service, and administration's side of them.
 * Subjects and messages are personal text, erased when the member's account is deleted.
 */
@org.springframework.modulith.ApplicationModule(allowedDependencies = {
    "common", "security::api", "membership::api", "notifications::api"})
package com.jovx.api.support;
