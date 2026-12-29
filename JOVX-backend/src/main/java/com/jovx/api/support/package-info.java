/**
 * Support tickets: conversations of members and partner owners with customer service, and administration's side
 * of them. A partner's messages are stored like a member's (sender type MEMBER is "the customer").
 * Subjects and messages are personal text, erased when the member's account is deleted.
 */
@org.springframework.modulith.ApplicationModule(allowedDependencies = {
    "common", "security::api", "membership::api", "partners::api", "notifications::api"})
package com.jovx.api.support;
