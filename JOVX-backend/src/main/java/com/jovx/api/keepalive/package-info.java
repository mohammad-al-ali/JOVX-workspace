/**
 * Infrastructure only: a scheduled self-ping through the public URL so a free hosting plan does not
 * spin the instance down. No endpoints, no persistence, no dependency on any business module.
 */
@org.springframework.modulith.ApplicationModule(allowedDependencies = {})
package com.jovx.api.keepalive;
