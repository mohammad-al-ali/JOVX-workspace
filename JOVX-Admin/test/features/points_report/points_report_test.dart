import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/features/points_report/data/api_points_report_repository.dart';
import 'package:jovx_admin_flutter/features/points_report/domain/points_report.dart';
import 'package:jovx_admin_flutter/features/points_report/points_report_providers.dart';
import 'package:jovx_admin_flutter/features/points_report/presentation/points_report_screen.dart';
import 'package:jovx_api_client/jovx_api_client.dart' show AuthTokens, JovxApi, TokenStore, createJovxDio;

class _Server implements HttpClientAdapter {
  int status = 200;
  Object? body = {};
  final requests = <Uri>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? data, Future<void>? cancel) async {
    requests.add(options.uri);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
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

const _overview = PointsOverview(
  all: PointsAmounts(total: 25000, active: 20000, frozen: 5000),
  partners: PointsAmounts(total: 15000, active: 13000, frozen: 2000),
  members: PointsAmounts(total: 10000, active: 7000, frozen: 3000),
  holders: [
    PointsHolder(
      kind: PointsHolderKind.partner,
      id: 'p1',
      name: 'محمصة الحارة',
      state: PointsHolderState.active,
      points: PointsAmounts(total: 15000, active: 15000),
    ),
    PointsHolder(
      kind: PointsHolderKind.member,
      id: 'm1',
      name: 'حارث',
      memberNumber: 'JVX-000001',
      state: PointsHolderState.membershipEnded,
      points: PointsAmounts(total: 2000, frozen: 2000),
    ),
  ],
);

class _Fake implements PointsReportRepository {
  PointsReportFailure? fails;

  @override
  Future<PointsOverview> overview() async {
    if (fails != null) throw PointsReportException(fails!);
    return _overview;
  }

  @override
  Future<PointsPeriod> period({DateTime? from, DateTime? to}) async => PointsPeriod(
    from: DateTime(2026, 12),
    to: DateTime(2026, 12, 25),
    bought: 500,
    granted: 120,
    partners: const [
      PartnerMovement(partnerId: 'p1', name: 'محمصة الحارة', bought: 500, granted: 120),
      PartnerMovement(partnerId: 'p2', name: 'بلا حركة'),
    ],
  );
}

void main() {
  group('ApiPointsReportRepository', () {
    late _Server server;
    late ApiPointsReportRepository repository;

    setUp(() {
      server = _Server();
      final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())..httpClientAdapter = server;
      repository = ApiPointsReportRepository(JovxApi(dio));
    });

    test('reads the overview with each holder and why it is frozen', () async {
      server.body = {
        'all': {'total': 45, 'active': 30, 'frozen': 15},
        'partners': {'total': 30, 'active': 30, 'frozen': 0},
        'members': {'total': 15, 'active': 0, 'frozen': 15},
        'holders': [
          {
            'kind': 'MEMBER',
            'id': 'm1',
            'name': 'حارث',
            'memberNumber': 'JVX-1',
            'state': 'MEMBER_STOPPED',
            'points': {'total': 15, 'active': 0, 'frozen': 15},
          },
        ],
      };
      final overview = await repository.overview();
      expect(server.requests.single.path, '/api/v1/admin/points/overview');
      expect(overview.all.total, 45);
      expect(overview.holders.single.kind, PointsHolderKind.member);
      expect(overview.holders.single.state, PointsHolderState.memberStopped);
      expect(overview.holders.single.points.frozen, 15);
    });

    test('asks for a period by its days', () async {
      server.body = {'from': '2026-11-01', 'to': '2026-11-30', 'rows': <Object>[], 'bought': 7};
      final period = await repository.period(from: DateTime(2026, 11), to: DateTime(2026, 11, 30));
      expect(server.requests.single.queryParameters, {'from': '2026-11-01', 'to': '2026-11-30'});
      expect(period.bought, 7);
      expect(period.to, DateTime(2026, 11, 30));
    });

    test('a refusal is a forbidden failure', () async {
      server
        ..status = 403
        ..body = {'code': 'FORBIDDEN', 'status': 403};
      await expectLater(
        repository.overview(),
        throwsA(isA<PointsReportException>().having((e) => e.reason, 'reason', PointsReportFailure.forbidden)),
      );
    });
  });

  group('the points report page', () {
    Future<void> open(WidgetTester tester, _Fake repository) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [pointsReportRepositoryProvider.overrideWithValue(repository)],
          child: MaterialApp(
            theme: buildAdminTheme(),
            home: const Directionality(textDirection: TextDirection.rtl, child: PointsReportScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the total, and the frozen filter keeps only who holds frozen points', (tester) async {
      await open(tester, _Fake());
      expect(find.text('25,000'), findsOneWidget);
      expect(find.byKey(const Key('points-holder-p1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('points-bucket-frozen')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('points-holder-p1')), findsNothing);
      expect(find.byKey(const Key('points-holder-m1')), findsOneWidget);
      expect(find.textContaining('العضوية منتهية'), findsOneWidget);
      await tester.tap(find.byKey(const Key('points-kind-partner')));
      await tester.pumpAndSettle();
      expect(find.text('لا يوجد أحد ضمن هذا التصنيف.'), findsOneWidget);
    });

    testWidgets('the period tab lists only partners that moved', (tester) async {
      await open(tester, _Fake());
      await tester.tap(find.text('حسب الفترة'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('points-movement-p1')), findsOneWidget);
      expect(find.byKey(const Key('points-movement-p2')), findsNothing);
    });

    testWidgets('an overview that cannot be read offers a retry', (tester) async {
      final repository = _Fake()..fails = PointsReportFailure.network;
      await open(tester, repository);
      expect(find.text('تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.'), findsOneWidget);
      repository.fails = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('25,000'), findsOneWidget);
    });
  });
}
