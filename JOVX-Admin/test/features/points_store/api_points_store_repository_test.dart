import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/points_store/data/api_points_store_repository.dart';
import 'package:jovx_admin_flutter/features/points_store/domain/points_store.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import 'points_store_fakes.dart';

void main() {
  late FakeServer server;
  late ApiPointsStoreRepository repository;

  void serve(ResponseBody Function(RequestOptions) respond) {
    server = FakeServer(respond);
    final dio = createJovxDio(baseUrl: 'http://test', tokens: NoTokens())
      ..httpClientAdapter = server;
    repository = ApiPointsStoreRepository(JovxApi(dio), baseUrl: 'http://api');
  }

  const draft = RewardProductDraft(
    name: 'سماعة',
    description: 'وصف',
    pointsPrice: 100,
    stock: 7,
    pickupPlace: 'الفرع الرئيسي',
    pickupMonths: 3,
  );

  test('reads products with paging and completes the picture address', () async {
    serve(
      (_) => jsonResponse(200, {
        'items': [
          productJson('a', image: '/public/images/rewards/a/1.jpg'),
          productJson('b', stock: 0, visibility: 'HIDDEN'),
        ],
        'total': 5,
        'offset': 2,
        'limit': 20,
      }),
    );
    final page = await repository.products(offset: 2);
    final request = server.requests.single;
    expect(request.path, '/api/v1/admin/rewards/products');
    expect(request.queryParameters, {'offset': 2, 'limit': 20});
    expect(page.total, 5);
    expect(page.items.first.imageUrl, 'http://api/public/images/rewards/a/1.jpg');
    expect(page.items.last.published, isFalse);
    expect(page.items.last.soldOut, isTrue);
  });

  test('creates with the request id, the months and the visibility', () async {
    serve((_) => jsonResponse(201, productJson('a')));
    await repository.createProduct(draft, published: false, requestId: 'r-1');
    expect(bodyOf(server.requests.single), {
      'requestId': 'r-1',
      'name': 'سماعة',
      'description': 'وصف',
      'pointsPrice': 100,
      'stock': 7,
      'pickupPlace': 'الفرع الرئيسي',
      'pickupMonths': 3,
      'visibility': 'HIDDEN',
    });
  });

  test('an edit carries the final stock and the expected stock', () async {
    serve((_) => jsonResponse(200, productJson('a', stock: 7)));
    await repository.updateProduct('a', draft, expectedStock: 5);
    final request = server.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/api/v1/admin/rewards/products/a');
    final body = bodyOf(request)! as Map;
    expect(body['stock'], 7);
    expect(body['expectedStock'], 5);
  });

  test('visibility is sent as PUBLISHED or HIDDEN', () async {
    serve((_) => jsonResponse(200, productJson('a')));
    await repository.setPublished('a', true);
    await repository.setPublished('a', false);
    expect(server.requests[0].path, '/api/v1/admin/rewards/products/a/visibility');
    expect(bodyOf(server.requests[0]), {'visibility': 'PUBLISHED'});
    expect(bodyOf(server.requests[1]), {'visibility': 'HIDDEN'});
  });

  test('uploads the picture as the multipart part "file"', () async {
    final dir = await Directory.systemTemp.createTemp('reward');
    addTearDown(() async {
      try {
        await dir.delete(recursive: true);
      } on FileSystemException {
        // Left to the system's temporary folder cleanup.
      }
    });
    final file = File('${dir.path}/gift.png')..writeAsBytesSync([1, 2, 3]);
    serve((_) => jsonResponse(200, productJson('a', image: '/i.jpg')));
    await repository.uploadImage('a', file.path);
    final request = server.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/api/v1/admin/rewards/products/a/image');
    final form = request.data as FormData;
    expect(form.files.single.key, 'file');
    expect(form.files.single.value.contentType.toString(), 'image/png');
  });

  test('the log sends the status, the search and the offset', () async {
    serve(
      (_) => jsonResponse(200, {
        'items': [reservationJson('r1', status: 'CANCELLED', reason: 'نفد')],
        'total': 1,
        'offset': 0,
        'limit': 20,
      }),
    );
    final page = await repository.reservations(
      status: ReservationStatus.cancelled,
      search: ' سارة ',
    );
    expect(server.requests.single.path, '/api/v1/admin/rewards/reservations');
    expect(server.requests.single.queryParameters, {
      'status': 'CANCELLED',
      'search': 'سارة',
      'offset': 0,
      'limit': 20,
    });
    expect(page.items.single.status, ReservationStatus.cancelled);
    expect(page.items.single.cancelReason, 'نفد');
  });

  test('the log without a status or search sends neither', () async {
    serve(
      (_) => jsonResponse(200, {'items': [], 'total': 0, 'offset': 0, 'limit': 20}),
    );
    await repository.reservations();
    expect(server.requests.single.queryParameters, {'offset': 0, 'limit': 20});
  });

  test('cancels with the reason', () async {
    serve((_) => jsonResponse(200, reservationJson('r1', status: 'CANCELLED')));
    await repository.cancel('r1', 'نفد المخزون');
    final request = server.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/api/v1/admin/rewards/reservations/r1/cancellation');
    expect(bodyOf(request), {'reason': 'نفد المخزون'});
  });

  test('scans a code, then delivers with the scan id', () async {
    serve((options) {
      if (options.path.endsWith('/scans')) {
        return jsonResponse(201, {
          'scanId': 's1',
          'method': 'QR',
          'expiresAt': '2026-12-20T10:05:00Z',
          'member': {'name': 'سارة', 'memberNumber': '1001', 'maskedCard': '**** 1'},
          'reservations': [
            {
              'id': 'r1',
              'productName': 'سماعة',
              'pointsPaid': 100,
              'pickupPlace': 'الفرع',
              'reservedAt': '2026-12-01T10:00:00Z',
              'lastDay': '2027-03-01',
              'expiresAt': '2027-03-01T21:00:00Z',
            },
          ],
        });
      }
      return jsonResponse(200, reservationJson('r1', status: 'DELIVERED'));
    });
    final scan = await repository.scan('JX2.abc');
    expect(bodyOf(server.requests[0]), {'code': 'JX2.abc'});
    expect(scan.id, 's1');
    expect(scan.member.name, 'سارة');
    expect(scan.reservations.single.id, 'r1');
    final done = await repository.deliver(scan.id, 'r1');
    expect(server.requests[1].path, '/api/v1/admin/rewards/pickups/s1/deliveries');
    expect(bodyOf(server.requests[1]), {'reservationId': 'r1'});
    expect(done.status, ReservationStatus.delivered);
  });

  // Each code goes through the call that can actually return it.
  final calls = <String, Future<Object?> Function()>{
    'update': () => repository.updateProduct('a', draft, expectedStock: 1),
    'create': () => repository.createProduct(draft, published: true, requestId: 'r'),
    'product': () => repository.product('a'),
    'image': () => repository.uploadImage('a', 'missing.png'),
    'cancel': () => repository.cancel('r1', 'x'),
    'scan': () => repository.scan('JX2.x'),
    'deliver': () => repository.deliver('s1', 'r1'),
    'list': () => repository.reservations(search: 'x'),
  };
  for (final (call, code, status, reason) in const [
    ('update', 'REWARD_STOCK_CHANGED', 409, PointsStoreFailure.stockChanged),
    ('product', 'REWARD_PRODUCT_NOT_FOUND', 404, PointsStoreFailure.productNotFound),
    ('create', 'INVALID_REWARD_NAME', 400, PointsStoreFailure.invalidName),
    ('create', 'INVALID_REWARD_PRICE', 400, PointsStoreFailure.invalidPrice),
    ('create', 'INVALID_REWARD_STOCK', 400, PointsStoreFailure.invalidStock),
    ('create', 'INVALID_PICKUP_PLACE', 400, PointsStoreFailure.invalidPickupPlace),
    ('create', 'INVALID_PICKUP_MONTHS', 400, PointsStoreFailure.invalidPickupMonths),
    ('update', 'INVALID_REQUEST', 400, PointsStoreFailure.invalidRequest),
    ('create', 'INVALID_REQUEST', 400, PointsStoreFailure.invalidRequest),
    ('cancel', 'INVALID_REQUEST', 400, PointsStoreFailure.invalidRequest),
    ('image', 'IMAGE_TOO_LARGE', 413, PointsStoreFailure.imageTooLarge),
    ('image', 'IMAGE_TYPE_NOT_ALLOWED', 400, PointsStoreFailure.imageType),
    ('image', 'IMAGE_UPLOAD_IN_PROGRESS', 409, PointsStoreFailure.imageBusy),
    ('image', 'IMAGE_STORAGE_FAILED', 502, PointsStoreFailure.imageStorage),
    ('cancel', 'INVALID_CANCEL_REASON', 400, PointsStoreFailure.invalidCancelReason),
    ('cancel', 'REWARD_RESERVATION_NOT_FOUND', 404, PointsStoreFailure.reservationNotFound),
    ('cancel', 'REWARD_ALREADY_DELIVERED', 409, PointsStoreFailure.alreadyDelivered),
    ('cancel', 'REWARD_EXPIRED', 409, PointsStoreFailure.reservationExpired),
    ('cancel', 'REWARD_DEADLINE_PASSED', 409, PointsStoreFailure.deadlinePassed),
    ('deliver', 'REWARD_CANCELLED', 409, PointsStoreFailure.reservationCancelled),
    ('deliver', 'SCAN_EXPIRED', 409, PointsStoreFailure.scanExpired),
    ('deliver', 'SCAN_NOT_FOUND', 404, PointsStoreFailure.scanNotFound),
    ('scan', 'REWARD_FAMILY_CODE_NOT_ALLOWED', 403, PointsStoreFailure.familyCodeNotAllowed),
    ('scan', 'MEMBER_SCAN_INVALID', 400, PointsStoreFailure.scanInvalid),
    ('scan', 'MEMBERSHIP_EXPIRED', 409, PointsStoreFailure.membershipExpired),
    ('scan', 'CARD_NOT_ACTIVE', 409, PointsStoreFailure.cardNotActive),
    ('list', 'INVALID_QUERY', 400, PointsStoreFailure.invalidQuery),
  ]) {
    test('$call: $code is reported as ${reason.name}', () async {
      // The image call needs a real file to reach the server.
      final dir = Directory.systemTemp.createTempSync('reward-code');
      addTearDown(() {
        try {
          dir.deleteSync(recursive: true);
        } on FileSystemException {
          // The upload may still hold the file open on Windows.
        }
      });
      final file = File('${dir.path}/a.png')..writeAsBytesSync([1]);
      serve((_) => jsonResponse(status, {'code': code, 'message': code}));
      final run = call == 'image'
          ? () => repository.uploadImage('a', file.path)
          : calls[call]!;
      await expectLater(
        run(),
        throwsA(
          isA<PointsStoreException>().having((e) => e.reason, 'reason', reason),
        ),
      );
    });
  }

  test('a refusal without a known code is forbidden or unknown', () async {
    serve((_) => jsonResponse(403, {'code': 'FORBIDDEN', 'message': 'no'}));
    await expectLater(
      repository.scan('x'),
      throwsA(isA<PointsStoreException>().having((e) => e.reason, 'reason', PointsStoreFailure.forbidden)),
    );
    serve((_) => jsonResponse(500, {'code': 'BOOM', 'message': 'x'}));
    await expectLater(
      repository.scan('x'),
      throwsA(isA<PointsStoreException>().having((e) => e.reason, 'reason', PointsStoreFailure.unknown)),
    );
  });
}
