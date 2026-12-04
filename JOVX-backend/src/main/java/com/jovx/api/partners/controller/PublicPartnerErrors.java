package com.jovx.api.partners.controller;

import com.jovx.api.common.ApiError;
import org.springframework.context.annotation.Profile;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;

/**
 * The public stores routes promise {@code INVALID_QUERY} for every bad query value, including a parameter of the
 * wrong type ({@code limit=abc}, {@code cityId=x}). Scoped to this controller on purpose: other endpoints keep their
 * own answer for the same mistake.
 */
@RestControllerAdvice(assignableTypes = PublicPartnerController.class)
@Order(Ordered.HIGHEST_PRECEDENCE)
@Profile("local-postgres")
class PublicPartnerErrors {
  @ExceptionHandler(MethodArgumentTypeMismatchException.class)
  ResponseEntity<ApiError> wrongType() {
    return ResponseEntity.status(400).cacheControl(CacheControl.noStore()).body(new ApiError("INVALID_QUERY", 400));
  }
}
