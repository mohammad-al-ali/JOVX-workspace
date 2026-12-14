import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart'
    show JovxApiException;
import 'package:jovx_flutter_clean/features/partners/data/spring_partner_favourites_repository.dart';

class _Server implements HttpClientAdapter {
  _Server(this.answer);

  /// The status and JSON body for a request, or a thrown error.
  final (int, Object?) Function(RequestOptions) answer;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? request,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    final (status, body) = answer(options);
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _NoTokens implements spring.TokenStore {
  @override
  Future<spring.AuthTokens?> read() async => null;
  @override
  Future<void> write(spring.AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

(SpringPartnerFavouritesRepository, _Server) _api(
  (int, Object?) Function(RequestOptions) answer,
) {
  final server = _Server(answer);
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())
    ..httpClientAdapter = server;
  return (SpringPartnerFavouritesRepository(api: spring.JovxApi(dio)), server);
}

Future<JovxApiException> _failure(Future<Object?> call) async {
  try {
    await call;
  } on JovxApiException catch (error) {
    return error;
  }
  fail('expected the call to fail');
}

void main() {
  group('ids', () {
    test('reads every partner the account marked', () async {
      final (repository, server) = _api(
        (_) => (
          200,
          {
            'partnerIds': ['p-1', ' p-2 ', '', 'p-3'],
          },
        ),
      );
      expect(await repository.ids(), {'p-1', 'p-2', 'p-3'});
      final request = server.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/api/v1/member/partner-favourites');
    });

    test('an account with none gets an empty set', () async {
      final (repository, _) = _api((_) => (200, {'partnerIds': <String>[]}));
      expect(await repository.ids(), isEmpty);
    });

    test(
      'an answer without the list is no favourites, not a failure',
      () async {
        final (repository, _) = _api((_) => (200, <String, Object?>{}));
        expect(await repository.ids(), isEmpty);
      },
    );
  });

  group('set', () {
    test('marking sends PUT for the partner', () async {
      final (repository, server) = _api((_) => (204, null));
      await repository.set('p-1', favourite: true);
      final request = server.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/api/v1/member/partners/p-1/favourite');
    });

    test('removing sends DELETE for the partner', () async {
      final (repository, server) = _api((_) => (204, null));
      await repository.set('p-1', favourite: false);
      final request = server.requests.single;
      expect(request.method, 'DELETE');
      expect(request.path, '/api/v1/member/partners/p-1/favourite');
    });
  });

  group('errors', () {
    test('a partner members cannot see is PARTNER_NOT_FOUND', () async {
      final (repository, _) = _api(
        (_) => (404, {'code': 'PARTNER_NOT_FOUND', 'message': 'no'}),
      );
      final error = await _failure(repository.set('p-1', favourite: true));
      expect(error.code, 'PARTNER_NOT_FOUND');
      expect(error.status, 404);
    });

    test('a session that ended is AUTH_REQUIRED, on every call', () async {
      final (repository, _) = _api((_) => (401, {'code': 'UNAUTHENTICATED'}));
      for (final call in [
        repository.ids(),
        repository.set('p-1', favourite: true),
        repository.set('p-1', favourite: false),
      ]) {
        final error = await _failure(call);
        expect(error.code, 'AUTH_REQUIRED');
        expect(error.status, 401);
      }
    });

    test('a malformed id is the server\'s 400, not a crash', () async {
      final (repository, _) = _api((_) => (400, {'code': 'INVALID_REQUEST'}));
      final error = await _failure(repository.set('x', favourite: true));
      expect(error.code, 'INVALID_REQUEST');
      expect(error.status, 400);
    });

    test('an answer without a code keeps the status', () async {
      final (repository, _) = _api((_) => (500, <String, Object?>{}));
      final error = await _failure(repository.ids());
      expect(error.code, 'HTTP_500');
      expect(error.status, 500);
    });

    test('a lost connection is NETWORK_ERROR', () async {
      final dio = spring.createJovxDio(
        baseUrl: 'http://test',
        tokens: _NoTokens(),
      )..httpClientAdapter = _Offline();
      final repository = SpringPartnerFavouritesRepository(
        api: spring.JovxApi(dio),
      );
      final error = await _failure(repository.ids());
      expect(error.code, 'NETWORK_ERROR');
    });
  });
}

class _Offline implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? request,
    Future<void>? cancel,
  ) => throw DioException(
    requestOptions: options,
    type: DioExceptionType.connectionError,
  );

  @override
  void close({bool force = false}) {}
}
