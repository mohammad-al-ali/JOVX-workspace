/**
 * Ad spaces (owner decisions 2026-12-04): three fixed places in the member app with an administration on/off switch,
 * campaigns with one image and an optional partner or product destination, a time window and a priority, and daily
 * view and click counts without any personal data. Also the single promo banner (image, title, one line of text) of
 * the points page and points store page (owner decisions 2026-12-20), managed with the same permission.
 */
@org.springframework.modulith.ApplicationModule(
    allowedDependencies = {"common", "security::api", "partners::api", "catalog::api", "mediacleanup::api"})
package com.jovx.api.ads;
