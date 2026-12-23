import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/product_review/data/api_product_review_repository.dart';
import 'package:jovx_admin_flutter/features/product_review/domain/product_review.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

class _Request {
  _Request(this.method, this.path, this.query, this.body);
  final String method;
  final String path;
  final Map<String, String> query;
  final Object? body;
}

class _Server implements HttpClientAdapter {
  ResponseBody Function(_Request request) respond = (_) => _json(200, {});
  final requests = <_Request>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    final bytes = <int>[];
    if (body != null) {
      await for (final chunk in body) {
        bytes.addAll(chunk);
      }
    }
    final request = _Request(
      options.method,
      options.uri.path,
      options.uri.queryParameters,
      bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes)),
    );
    requests.add(request);
    return respond(request);
  }

  @override
  void close({bool force = false}) {}
}

class _Tokens implements TokenStore {
  AuthTokens? tokens = const AuthTokens(accessToken: 'access', refreshToken: 'refresh');
  @override
  Future<AuthTokens?> read() async => tokens;
  @override
  Future<void> write(AuthTokens value) async => tokens = value;
  @override
  Future<void> clear() async => tokens = null;
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

void main() {
  late _Server server;
  late ApiProductReviewRepository repository;

  setUp(() {
    server = _Server();
    final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())..httpClientAdapter = server;
    repository = ApiProductReviewRepository(JovxApi(dio), baseUrl: 'http://api.test');
  });

  test('lists one state and maps the product, nulls and pictures included', () async {
    server.respond = (_) => _json(200, [
      {
        'id': 'p1',
        'storeId': 's1',
        'storeName': ' متجر الأمل ',
        'categoryName': 'غذائيات',
        'name': 'قهوة',
        'description': null,
        'priceAmount': 40000,
        'currency': 'SYP',
        'customMemberPrice': true,
        'memberPriceAmount': 34000,
        'points': 40,
        'memberPoints': 52,
        'stockTracked': false,
        'stock': null,
        'reviewStatus': 'REJECTED',
        'reviewReason': 'الصورة غير واضحة',
        'published': true,
        'visibleToMembers': false,
        'images': [
          {'id': 'i2', 'position': 1, 'url': 'https://cdn.test/b.jpg'},
          {'id': 'i1', 'position': 0, 'url': '/api/v1/public/images/a.jpg'},
        ],
        'updatedAt': '2026-12-20T10:00:00Z',
      },
    ]);
    final product = (await repository.list(ProductReviewStatus.rejected)).single;
    expect(server.requests.single.method, 'GET');
    expect(server.requests.single.path, '/api/v1/admin/catalog/products');
    expect(server.requests.single.query['status'], 'REJECTED');
    expect(product.name, 'قهوة');
    expect(product.storeName, 'متجر الأمل');
    expect(product.categoryName, 'غذائيات');
    expect(product.description, isEmpty);
    expect((product.priceAmount, product.memberPriceAmount, product.customMemberPrice), (40000, 34000, true));
    expect((product.points, product.memberPoints), (40, 52));
    expect((product.stockTracked, product.stock), (false, null));
    expect(product.status, ProductReviewStatus.rejected);
    expect(product.reviewReason, 'الصورة غير واضحة');
    expect(product.visibleToMembers, isFalse);
    expect(product.imageUrls, ['http://api.test/api/v1/public/images/a.jpg', 'https://cdn.test/b.jpg']);
    expect(product.updatedAt, DateTime.utc(2026, 12, 20, 10));
  });

  test('each decision goes to its own path; reasons are sent trimmed', () async {
    server.respond = (_) => _json(200, {'id': 'p1'});
    await repository.approve('p1');
    await repository.reject('p1', '  السعر خاطئ ');
    await repository.hide('p1', 'مخالف');
    expect(server.requests.map((r) => r.method), everyElement('POST'));
    expect(server.requests.map((r) => r.path), [
      '/api/v1/admin/catalog/products/p1/approve',
      '/api/v1/admin/catalog/products/p1/reject',
      '/api/v1/admin/catalog/products/p1/hide',
    ]);
    expect((server.requests[1].body as Map)['reason'], 'السعر خاطئ');
    expect((server.requests[2].body as Map)['reason'], 'مخالف');
  });

  test('the server\'s refusals become named failures', () async {
    Future<void> expectFailure(int status, String code, ProductReviewFailure expected) async {
      server.respond = (_) => _json(status, {'code': code, 'message': 'x'});
      await expectLater(
        repository.approve('p1'),
        throwsA(isA<ProductReviewException>().having((e) => e.reason, 'reason', expected)),
      );
    }

    await expectFailure(409, 'PRODUCT_NOT_PENDING', ProductReviewFailure.notPending);
    await expectFailure(409, 'PRODUCT_NOT_APPROVED', ProductReviewFailure.notApproved);
    await expectFailure(404, 'PRODUCT_NOT_FOUND', ProductReviewFailure.notFound);
    await expectFailure(400, 'REASON_REQUIRED', ProductReviewFailure.reasonRequired);
    await expectFailure(400, 'INVALID_REQUEST', ProductReviewFailure.invalidReason);
    await expectFailure(403, 'FORBIDDEN', ProductReviewFailure.forbidden);
    await expectFailure(500, 'ANYTHING', ProductReviewFailure.unknown);
  });

  test('a failed read is a named failure too', () async {
    server.respond = (_) => _json(403, {'code': 'FORBIDDEN', 'message': 'x'});
    await expectLater(
      repository.list(ProductReviewStatus.pending),
      throwsA(isA<ProductReviewException>().having((e) => e.reason, 'reason', ProductReviewFailure.forbidden)),
    );
  });
}
