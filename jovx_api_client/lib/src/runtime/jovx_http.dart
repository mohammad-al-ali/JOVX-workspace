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
    path == '/api/v1/member/claim' ||
    path == '/api/v1/member/card-state' ||
    path == '/api/v1/member/card-login';

/// Builds the single [Dio] both apps use for every API call.
///
/// * attaches `Authorization: Bearer ...` to non-public calls,
/// * on a 401 refreshes the session once (concurrent calls share one refresh) and retries,
/// * only when the refresh endpoint answers 401 clears the tokens and calls [onSessionExpired]
///   (no answer, a server or proxy fault, or an unexpected body keeps the session),
/// * never follows redirects: an API has none, and a redirect must not carry tokens elsewhere,
/// * drops JSON keys whose value is `null` from every answer: the API writes absent values as
///   `null`, while the generated models read "absent" as a missing key and reject an explicit `null`,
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
    followRedirects: false,
    headers: const {'Accept': 'application/json'},
  ));
  dio.interceptors
    ..add(const _AbsentAsMissingInterceptor())
    ..add(_AuthInterceptor(dio, baseUrl, tokens, onSessionExpired))
    ..addAll(extraInterceptors);
  return dio;
}

/// Removes `null`-valued keys from decoded JSON answers, at any depth.
final class _AbsentAsMissingInterceptor extends Interceptor {
  const _AbsentAsMissingInterceptor();

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    response.data = _withoutNulls(response.data);
    handler.next(response);
  }

  static Object? _withoutNulls(Object? value) {
    if (value is Map) {
      return <String, Object?>{
        for (final entry in value.entries)
          if (entry.value != null) entry.key as String: _withoutNulls(entry.value),
      };
    }
    if (value is List) return [for (final item in value) _withoutNulls(item)];
    return value;
  }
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
      // A bare Dio (same transport, same limits) so this call never re-enters the
      // interceptor and a hung refresh cannot block every request waiting on it.
      final bare = Dio(BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: _dio.options.connectTimeout,
        receiveTimeout: _dio.options.receiveTimeout,
        followRedirects: false,
      ))
        ..httpClientAdapter = _dio.httpClientAdapter;
      final result = await AuthControllerClient(bare).refresh(body: Refresh(refreshToken: stored.refreshToken));
      final session = result.session;
      final access = session?.accessToken;
      final refresh = session?.refreshToken;
      if (access == null || refresh == null) return null;
      final next = AuthTokens(accessToken: access, refreshToken: refresh);
      // Signed out or signed in again while refreshing: never restore the old session.
      if (!await _stillStored(stored)) return null;
      await _tokens.write(next);
      return next;
    } on DioException catch (error) {
      // Only the server saying "this refresh token is not valid" (401) ends the session.
      // No answer, 5xx, 429, or a 400/403/404 from a proxy or a half-finished deploy says
      // nothing about the session: keep it and fail just this request.
      if (error.response?.statusCode == 401) return _expire(stored);
      return null;
    } on Object {
      // A 200 with a body we cannot read is a server fault, not a rejected session.
      return null;
    }
  }

  Future<bool> _stillStored(AuthTokens tokens) async =>
      (await _tokens.read())?.refreshToken == tokens.refreshToken;

  Future<AuthTokens?> _expire(AuthTokens rejected) async {
    if (await _stillStored(rejected)) {
      await _tokens.clear();
      _onExpired?.call();
    }
    return null;
  }

  DioException _withFailure(DioException error) =>
      error.error is ApiFailure ? error : error.copyWith(error: ApiFailure.from(error));
}
