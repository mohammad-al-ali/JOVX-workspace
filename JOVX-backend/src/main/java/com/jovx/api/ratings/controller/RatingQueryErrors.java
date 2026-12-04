package com.jovx.api.ratings.controller;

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
 * Like the public stores list: a path or query value of the wrong type ({@code limit=abc}, a malformed id) is
 * {@code INVALID_QUERY}. Scoped to the rating controllers.
 */
@RestControllerAdvice(assignableTypes = {PublicRatingController.class, MemberRatingController.class,
    PartnerRatingController.class, AdminRatingController.class})
@Order(Ordered.HIGHEST_PRECEDENCE)
@Profile("local-postgres")
class RatingQueryErrors {
  @ExceptionHandler(MethodArgumentTypeMismatchException.class)
  ResponseEntity<ApiError> wrongType() {
    return ResponseEntity.status(400).cacheControl(CacheControl.noStore()).body(new ApiError("INVALID_QUERY", 400));
  }
}
