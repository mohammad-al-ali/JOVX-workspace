import 'dart:async';

import 'package:dio/dio.dart';

import '../generated/exports.dart' show AuthControllerClient, Refresh;
import 'api_failure.dart';
import 'auth_tokens.dart';

/// Paths that are called without a session (login, refresh, logout, public data).
bool _isPublic(String path) =>
    path.startsWith('/api/v1/auth/') ||
    path.startsWith('/api/v1/public/') ||
    path == '/api/v1/app-updates' ||
    path == '/api/v1/member/claim';

/// Builds the single [Dio] both apps use for every API call.
///
/// * attaches `Authorization: Bearer ...` to non-public calls,
/// * on a 401 refreshes the session once (concurrent calls share one refresh) and retries,
/// * when refresh fails clears the tokens and calls [onSessionExpired],
/// * turns every failure into an [ApiFailure] (available as `DioException.error`).
Dio createJovxDio({
  required String baseUrl,
  required TokenStore tokens,
  void Function()? onSessionExpired,
  Duration connectTimeout = const Duration(seconds: 15),
  Duration receiveTimeout = const Duration(seconds: 30),
  Iterable<Interceptor> extraInterceptors = const [],
}) {
  final dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: connectTimeout,
    receiveTimeout: receiveTimeout,
    headers: const {'Accept': 'application/json'},
  ));
  dio.interceptors
    ..add(_AuthInterceptor(dio, baseUrl, tokens, onSessionExpired))
    ..addAll(extraInterceptors);
  return dio;
}

final class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._dio, this._baseUrl, this._tokens, this._onExpired);

  final Dio _dio;
  final String _baseUrl;
  final TokenStore _tokens;
  final void Function()? _onExpired;
  Future<AuthTokens?>? _refreshing;

  static const _retried = 'jovx.retried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isPublic(options.path)) {
      final current = await _tokens.read();
      if (current != null) {
        options.headers['Authorization'] = 'Bearer ${current.accessToken}';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    final unauthorized = err.response?.statusCode == 401;
    if (unauthorized && !_isPublic(request.path) && request.extra[_retried] != true) {
      final fresh = await (_refreshing ??= _refresh().whenComplete(() => _refreshing = null));
      if (fresh != null) {
        request.extra[_retried] = true;
        request.headers['Authorization'] = 'Bearer ${fresh.accessToken}';
        try {
          return handler.resolve(await _dio.fetch<dynamic>(request));
        } on DioException catch (retryError) {
          return handler.next(_withFailure(retryError));
        }
      }
    }
    handler.next(_withFailure(err));
  }

  Future<AuthTokens?> _refresh() async {
    final stored = await _tokens.read();
    if (stored == null) {
      return null;
    }
    try {
      // A bare Dio (same transport) so this call never re-enters the interceptor.
      final bare = Dio(BaseOptions(baseUrl: _baseUrl))..httpClientAdapter = _dio.httpClientAdapter;
      final result = await AuthControllerClient(bare).refresh(body: Refresh(refreshToken: stored.refreshToken));
      final session = result.session;
      final access = session?.accessToken;
      final refresh = session?.refreshToken;
      if (access == null || refresh == null) throw StateError('Malformed refresh response');
      final next = AuthTokens(accessToken: access, refreshToken: refresh);
      await _tokens.write(next);
      return next;
    } on Object {
      await _tokens.clear();
      _onExpired?.call();
      return null;
    }
  }

  DioException _withFailure(DioException error) =>
      error.error is ApiFailure ? error : error.copyWith(error: ApiFailure.from(error));
}
