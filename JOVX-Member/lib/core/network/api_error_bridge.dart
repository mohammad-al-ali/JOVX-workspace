import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart' show ApiFailure;

import 'jovx_api.dart' show JovxApiException;

/// Turns a Spring API failure into the exception type that screens which are not
/// migrated yet already handle. Remove with the legacy `JovxApi`.
JovxApiException legacyApiException(Object error) {
  if (error is JovxApiException) return error;
  if (error is! DioException) return JovxApiException('REQUEST_FAILED');
  final failure = ApiFailure.from(error);
  final code = failure.isUnauthenticated
      ? 'AUTH_REQUIRED'
      : failure.code == 'NETWORK_UNAVAILABLE'
          ? 'NETWORK_ERROR'
          : failure.code;
  return JovxApiException(code, status: failure.status == 0 ? null : failure.status);
}
