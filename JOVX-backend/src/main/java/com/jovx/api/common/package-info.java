/**
 * Shared kernel every module may use, without business rules or persistence of its own: the error types
 * (dependency-free) and {@code storage}, the image processing and object storage that modules share.
 */
@org.springframework.modulith.ApplicationModule(type = org.springframework.modulith.ApplicationModule.Type.OPEN)
package com.jovx.api.common;
