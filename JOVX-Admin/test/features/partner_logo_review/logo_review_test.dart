import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_logo_review/data/api_logo_review_repository.dart';
import 'package:jovx_admin_flutter/features/partner_logo_review/domain/partner_logo_review.dart';
import 'package:jovx_admin_flutter/features/partner_logo_review/presentation/logo_review_screen.dart';
import 'package:jovx_admin_flutter/features/partner_logo_review/presentation/logo_review_strings.dart';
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

class _Fake implements LogoReviewRepository {
  _Fake(this.logos);
  List<PendingLogo> logos;
  LogoReviewFailure? loadFails;
  LogoReviewFailure? decideFails;
  final approved = <String>[];
  final rejected = <(String, String)>[];

  @override
  Future<List<PendingLogo>> pending() async {
    if (loadFails != null) throw LogoReviewException(loadFails!);
    return logos;
  }

  @override
  Future<void> approve(String partnerId, String storeId) async {
    if (decideFails != null) throw LogoReviewException(decideFails!);
    approved.add('$partnerId/$storeId');
    logos = [for (final l in logos) if (l.key != '$partnerId/$storeId') l];
  }

  @override
  Future<void> reject(String partnerId, String storeId, String reason) async {
    if (decideFails != null) throw LogoReviewException(decideFails!);
    rejected.add(('$partnerId/$storeId', reason));
    logos = [for (final l in logos) if (l.key != '$partnerId/$storeId') l];
  }
}

PendingLogo _logo(String partner, String store, {String? current}) => PendingLogo(
  partnerId: partner,
  storeId: store,
  storeName: 'متجر $store',
  ownerName: 'مالك $partner',
  pendingLogoUrl: 'https://img.test/$store-new.jpg',
  currentLogoUrl: current,
);

void main() {
  group('ApiLogoReviewRepository', () {
    late _Server server;
    late ApiLogoReviewRepository repository;

    setUp(() {
      server = _Server();
      final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())..httpClientAdapter = server;
      repository = ApiLogoReviewRepository(JovxApi(dio));
    });

    Future<LogoReviewFailure> failureOf(Future<Object?> Function() call) async {
      try {
        await call();
      } on LogoReviewException catch (error) {
        return error.reason;
      }
      fail('expected a LogoReviewException');
    }

    test('lists the waiting logos: the list is filtered on the server, each partner is read once', () async {
      server.respond = (r) {
        if (r.path == '/api/v1/admin/partners') {
          return _json(200, [
            {'partnerId': 'p1', 'ownerName': 'سامر'},
            {'partnerId': 'p2', 'ownerName': 'ليلى'},
          ]);
        }
        if (r.path == '/api/v1/admin/partners/p1') {
          return _json(200, {
            'partnerId': 'p1',
            'ownerName': ' سامر ',
            'stores': [
              {
                'id': 's1',
                'name': 'الأمل',
                'logoUrl': 'https://img.test/old.jpg',
                'pendingLogoUrl': 'https://img.test/new.jpg',
                'logoReviewStatus': 'PENDING',
              },
              // Approved earlier: nothing waits.
              {'id': 's2', 'name': 'الثاني', 'logoUrl': 'https://img.test/x.jpg', 'logoReviewStatus': 'APPROVED'},
            ],
          });
        }
        return _json(200, {
          'partnerId': 'p2',
          'ownerName': 'ليلى',
          'stores': [
            {'id': 's3', 'name': 'الجديد', 'pendingLogoUrl': 'https://img.test/n3.jpg', 'logoReviewStatus': 'PENDING'},
          ],
        });
      };
      final logos = await repository.pending();
      final list = server.requests.first;
      expect(list.query['logoReview'], 'PENDING');
      expect(server.requests.where((r) => r.path == '/api/v1/admin/partners/p1'), hasLength(1));
      expect(logos.map((l) => l.key), ['p1/s1', 'p2/s3']);
      expect(logos[0].ownerName, 'سامر');
      expect(logos[0].currentLogoUrl, 'https://img.test/old.jpg');
      expect(logos[0].pendingLogoUrl, 'https://img.test/new.jpg');
      expect(logos[1].currentLogoUrl, isNull, reason: 'a store with no logo yet');
    });

    test('approve and reject go to the store\'s own paths; the reason is sent trimmed', () async {
      server.respond = (_) => _json(200, {'storeId': 's1', 'logoReviewStatus': 'APPROVED'});
      await repository.approve('p1', 's1');
      await repository.reject('p1', 's1', '  الصورة غير واضحة ');
      expect(server.requests[0].method, 'POST');
      expect(server.requests[0].path, '/api/v1/admin/partners/p1/stores/s1/logo/approval');
      expect(server.requests[1].path, '/api/v1/admin/partners/p1/stores/s1/logo/rejection');
      expect((server.requests[1].body as Map)['reason'], 'الصورة غير واضحة');
    });

    test('the server\'s refusals become named failures, never raw codes', () async {
      server.respond = (_) => _json(409, {'code': 'LOGO_NOT_PENDING', 'message': 'x'});
      expect(await failureOf(() => repository.approve('p1', 's1')), LogoReviewFailure.notPending);
      server.respond = (_) => _json(404, {'code': 'STORE_NOT_FOUND', 'message': 'x'});
      expect(await failureOf(() => repository.approve('p1', 's1')), LogoReviewFailure.notFound);
      server.respond = (_) => _json(400, {'code': 'INVALID_REQUEST', 'message': 'x'});
      expect(await failureOf(() => repository.reject('p1', 's1', 'x')), LogoReviewFailure.invalidReason);
      server.respond = (_) => _json(403, {'code': 'FORBIDDEN', 'message': 'x'});
      expect(await failureOf(() => repository.approve('p1', 's1')), LogoReviewFailure.forbidden);
    });
  });

  group('LogoReviewScreen', () {
    Future<_Fake> open(WidgetTester tester, _Fake repo) async {
      await tester.binding.setSurfaceSize(const Size(420, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(textDirection: TextDirection.rtl, child: LogoReviewScreen(repository: repo)),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('lists each waiting logo with the new and the current picture; approving removes it', (tester) async {
      final repo = await open(tester, _Fake([_logo('p1', 's1', current: 'https://img.test/old.jpg'), _logo('p2', 's2')]));
      expect(find.text('متجر s1'), findsOneWidget);
      expect(find.text(LogoReviewStrings.owner('مالك p1')), findsOneWidget);
      expect(find.text(LogoReviewStrings.noCurrentLogo), findsOneWidget, reason: 'the second store has none yet');

      await tester.tap(find.byKey(const ValueKey('logo-approve-p1/s1')));
      await tester.pumpAndSettle();
      expect(repo.approved, ['p1/s1']);
      expect(find.text('متجر s1'), findsNothing);
      expect(find.text('متجر s2'), findsOneWidget);
      expect(find.text(LogoReviewStrings.approved), findsOneWidget);
    });

    testWidgets('a refusal needs a reason, which is sent as typed', (tester) async {
      final repo = await open(tester, _Fake([_logo('p1', 's1')]));
      await tester.tap(find.byKey(const ValueKey('logo-reject-p1/s1')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('logo-reject-confirm')));
      await tester.pumpAndSettle();
      expect(find.text(LogoReviewStrings.reasonRequired), findsOneWidget);
      expect(repo.rejected, isEmpty);

      await tester.enterText(find.byKey(const Key('logo-reject-reason')), 'الصورة غير واضحة');
      await tester.tap(find.byKey(const Key('logo-reject-confirm')));
      await tester.pumpAndSettle();
      expect(repo.rejected, [('p1/s1', 'الصورة غير واضحة')]);
      expect(find.text(LogoReviewStrings.empty), findsOneWidget);
      expect(find.text(LogoReviewStrings.rejected), findsOneWidget);
    });

    testWidgets('cancelling the reason sends nothing', (tester) async {
      final repo = await open(tester, _Fake([_logo('p1', 's1')]));
      await tester.tap(find.byKey(const ValueKey('logo-reject-p1/s1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(LogoReviewStrings.cancel));
      await tester.pumpAndSettle();
      expect(repo.rejected, isEmpty);
      expect(find.text('متجر s1'), findsOneWidget);
    });

    testWidgets('a logo someone else already decided is said so and leaves the list', (tester) async {
      final repo = await open(tester, _Fake([_logo('p1', 's1')]));
      repo.decideFails = LogoReviewFailure.notPending;
      repo.logos = const [];
      await tester.tap(find.byKey(const ValueKey('logo-approve-p1/s1')));
      await tester.pumpAndSettle();
      expect(find.text(LogoReviewStrings.decideFailure(LogoReviewFailure.notPending)), findsOneWidget);
      expect(find.text(LogoReviewStrings.empty), findsOneWidget);
    });

    testWidgets('a failed read says why and offers a retry; nothing is waiting says so', (tester) async {
      final repo = _Fake(const []);
      repo.loadFails = LogoReviewFailure.network;
      await open(tester, repo);
      expect(find.text(LogoReviewStrings.loadFailure(LogoReviewFailure.network)), findsOneWidget);
      repo.loadFails = null;
      await tester.tap(find.byKey(const Key('logo-review-retry')));
      await tester.pumpAndSettle();
      expect(find.text(LogoReviewStrings.empty), findsOneWidget);
    });
  });
}
