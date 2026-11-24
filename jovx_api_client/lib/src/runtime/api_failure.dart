import 'package:dio/dio.dart';

/// A failed API call in the shape every layer above can rely on.
///
/// [code] is the stable machine-readable identifier from the server's `ApiError` body
/// (for example `PARTNER_NOT_FOUND`); the UI maps it to a localized message in one place.
/// Network problems use the synthetic codes `NETWORK_UNAVAILABLE`, `NETWORK_TIMEOUT` and `REQUEST_CANCELLED`.
final class ApiFailure implements Exception {
  const ApiFailure({
    required this.code,
    required this.status,
    this.retryAfter,
  });

  final String code;

  /// HTTP status, or 0 when no response was received.
  final int status;

  /// Present on rate-limited responses (`Retry-After`).
  final Duration? retryAfter;

  bool get isUnauthenticated => status == 401;
  bool get isForbidden => status == 403;
  bool get isNetwork => status == 0;

  /// Converts any Dio failure into an [ApiFailure].
  factory ApiFailure.from(DioException error) {
    final existing = error.error;
    if (existing is ApiFailure) return existing;
    final response = error.response;
    if (response == null) {
      return ApiFailure(
        code: switch (error.type) {
          DioExceptionType.connectionTimeout ||
          DioExceptionType.sendTimeout ||
          DioExceptionType.receiveTimeout => 'NETWORK_TIMEOUT',
          DioExceptionType.cancel => 'REQUEST_CANCELLED',
          _ => 'NETWORK_UNAVAILABLE',
        },
        status: 0,
      );
    }
    final body = response.data;
    final code = body is Map && body['code'] is String
        ? body['code'] as String
        : 'HTTP_${response.statusCode ?? 0}';
    final seconds = int.tryParse(response.headers.value('retry-after') ?? '');
    return ApiFailure(
      code: code,
      status: response.statusCode ?? 0,
      retryAfter: seconds == null ? null : Duration(seconds: seconds),
    );
  }

  @override
  String toString() => 'ApiFailure($code, status: $status)';
}
