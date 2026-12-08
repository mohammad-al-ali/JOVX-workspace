import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/family/data/api_family_repository.dart';
import 'package:jovx_flutter_clean/features/family/domain/family_repository.dart';
import 'package:jovx_flutter_clean/features/family/presentation/family_controller.dart';
import 'package:jovx_flutter_clean/features/family/presentation/family_screen.dart';

class _Server implements HttpClientAdapter {
  _Server(this.answer);
  final (int, Object) Function(RequestOptions) answer;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? request, Future<void>? cancel) async {
    requests.add(options);
    final (status, body) = answer(options);
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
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

class _Sessions extends SessionStore {
  @override
  Future<StoredSession?> readMember() async => const StoredSession(accessToken: 'a', refreshToken: 'r');
}

(ApiFamilyRepository, _Server) _api((int, Object) Function(RequestOptions) answer) {
  final server = _Server(answer);
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())..httpClientAdapter = server;
  return (ApiFamilyRepository(sessions: _Sessions(), api: spring.JovxApi(dio)), server);
}

class _Fake implements FamilyRepository {
  final created = <Map<String, String>>[];
  final resets = <String>[];
  final removed = <String>[];
  Object? createFailure;
  int overviews = 0;
  var accounts = <FamilyAccount>[];

  @override
  Future<FamilyOverview> loadOverview() async {
    overviews++;
    return FamilyOverview(slots: 2, used: accounts.length, accounts: accounts);
  }

  @override
  Future<FamilyProfile> loadProfile() async => const FamilyProfile(
        name: 'ليلى',
        holderName: 'سامر',
        holderMemberNumber: 'JVX-000001',
        planName: 'ذهبية',
        expired: false,
        daysRemaining: 30,
        canShowQr: true,
      );

  @override
  Future<FamilyWallet> loadWallet() async => const FamilyWallet(familySavings: 5000, personalSavings: 1200, points: 80);

  @override
  Future<FamilyAccount> create({
    required String requestId,
    required String name,
    required String phone,
    required String pin,
  }) async {
    created.add({'requestId': requestId, 'name': name, 'phone': phone});
    final failure = createFailure;
    if (failure != null) throw failure;
    final account = FamilyAccount(id: 'a${accounts.length}', name: name, phone: phone);
    accounts = [...accounts, account];
    return account;
  }

  @override
  Future<void> resetPin(String accountId, String pin) async => resets.add(accountId);

  @override
  Future<void> remove(String accountId) async {
    removed.add(accountId);
    accounts = accounts.where((a) => a.id != accountId).toList();
  }
}

void main() {
  group('ApiFamilyRepository', () {
    test('reads the holder accounts and seats', () async {
      final (repository, server) = _api((_) => (
            200,
            {
              'slots': 3,
              'used': 1,
              'accounts': [
                {'id': 'a1', 'name': 'ليلى', 'phone': '0912345678', 'createdAt': '2026-12-01T08:00:00Z'},
              ],
            },
          ));
      final overview = await repository.loadOverview();
      expect(server.requests.single.path, '/api/v1/member/family-accounts');
      expect(overview.slots, 3);
      expect(overview.used, 1);
      expect(overview.full, isFalse);
      expect(overview.accounts.single.name, 'ليلى');
    });

    test('creates an account with the request id, name, phone and PIN', () async {
      final (repository, server) = _api(
        (_) => (201, {'id': 'a1', 'name': 'ليلى', 'phone': '0912345678', 'createdAt': '2026-12-01T08:00:00Z'}),
      );
      final account = await repository.create(
        requestId: '11111111-1111-4111-8111-111111111111',
        name: 'ليلى',
        phone: '0912345678',
        pin: '123456',
      );
      final request = server.requests.single;
      expect(request.method, 'POST');
      expect(request.data, {
        'requestId': '11111111-1111-4111-8111-111111111111',
        'name': 'ليلى',
        'phone': '0912345678',
        'pin': '123456',
      });
      expect(account.id, 'a1');
    });

    test('resets a PIN and removes an account on the account routes', () async {
      final (repository, server) = _api((_) => (204, <String, Object?>{}));
      await repository.resetPin('a1', '654321');
      await repository.remove('a1');
      expect(server.requests[0].method, 'PUT');
      expect(server.requests[0].path, '/api/v1/member/family-accounts/a1/pin');
      expect(server.requests[1].method, 'DELETE');
      expect(server.requests[1].path, '/api/v1/member/family-accounts/a1');
    });

    test('reads a family account profile', () async {
      final (repository, _) = _api((_) => (
            200,
            {
              'id': 'f1',
              'name': 'ليلى',
              'holderName': 'سامر',
              'holderMemberNumber': 'JVX-000001',
              'planName': 'ذهبية',
              'state': 'EXPIRED',
              'daysRemaining': 0,
              'canShowQr': false,
            },
          ));
      final profile = await repository.loadProfile();
      expect(profile.holderName, 'سامر');
      expect(profile.expired, isTrue);
      expect(profile.canShowQr, isFalse);
    });

    test('keeps the savings when the points balance fails', () async {
      final (repository, _) = _api((o) => o.path.endsWith('/savings')
          ? (200, {'holder': true, 'householdSize': 2, 'familySavings': 7000, 'personalSavings': 3000})
          : (500, {'code': 'INTERNAL'}));
      final wallet = await repository.loadWallet();
      expect(wallet.familySavings, 7000);
      expect(wallet.personalSavings, 3000);
      expect(wallet.points, isNull);
    });

    test('maps the server code of a refusal', () async {
      final (repository, _) = _api((_) => (409, {'code': 'FAMILY_SLOTS_FULL', 'message': 'full'}));
      await expectLater(
        repository.create(requestId: 'r', name: 'n', phone: 'p', pin: '123456'),
        throwsA(isA<JovxApiException>().having((e) => e.code, 'code', 'FAMILY_SLOTS_FULL')),
      );
    });
  });

  group('FamilyController', () {
    test('a retry of the same form keeps the request id; a changed form gets a new one', () async {
      final fake = _Fake()..createFailure = JovxApiException('NETWORK_ERROR');
      final controller = FamilyController(repository: fake, isFamilyAccount: false, random: Random(1));
      expect(await controller.add(name: 'ليلى', phone: '0911', pin: '123456'), 'NETWORK_ERROR');
      expect(await controller.add(name: 'ليلى', phone: '0911', pin: '123456'), 'NETWORK_ERROR');
      expect(await controller.add(name: 'ليلى', phone: '0922', pin: '123456'), 'NETWORK_ERROR');
      expect(fake.created[0]['requestId'], fake.created[1]['requestId']);
      expect(fake.created[2]['requestId'], isNot(fake.created[0]['requestId']));
      expect(fake.created[0]['requestId'], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    });

    test('a created account is listed after the reload and removal frees the seat', () async {
      final fake = _Fake();
      final controller = FamilyController(repository: fake, isFamilyAccount: false);
      await controller.load();
      expect(controller.overview!.used, 0);
      expect(await controller.add(name: 'ليلى', phone: '0911', pin: '123456'), isNull);
      expect(controller.overview!.accounts.single.name, 'ليلى');
      expect(await controller.remove('a0'), isNull);
      expect(controller.overview!.used, 0);
      expect(fake.removed, ['a0']);
    });

    test('a family account loads its profile, not the account list', () async {
      final fake = _Fake();
      final controller = FamilyController(repository: fake, isFamilyAccount: true);
      await controller.load();
      expect(controller.profile!.holderName, 'سامر');
      expect(controller.overview, isNull);
      expect(fake.overviews, 0);
      expect(controller.wallet!.personalSavings, 1200);
    });

    test('a failed load keeps the code for the screen', () async {
      final controller = FamilyController(repository: _Failing(), isFamilyAccount: false);
      await controller.load();
      expect(controller.loadError, 'NETWORK_ERROR');
      expect(controller.loading, isFalse);
    });
  });

  group('FamilyScreen', () {
    testWidgets('the holder sees the accounts and removes one after confirming', (tester) async {
      final fake = _Fake()..accounts = [const FamilyAccount(id: 'a1', name: 'ليلى', phone: '0911')];
      await tester.pumpWidget(MaterialApp(home: FamilyScreen(isFamilyAccount: false, repository: fake)));
      await tester.pumpAndSettle();
      expect(find.text('ليلى'), findsOneWidget);
      await tester.tap(find.byType(PopupMenuButton<bool>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إزالة الفرد'));
      await tester.pumpAndSettle();
      expect(fake.removed, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, 'إزالة الفرد'));
      await tester.pumpAndSettle();
      expect(fake.removed, ['a1']);
    });

    testWidgets('the add button is disabled when every seat is taken', (tester) async {
      final fake = _Fake()
        ..accounts = [
          const FamilyAccount(id: 'a1', name: 'ليلى', phone: '0911'),
          const FamilyAccount(id: 'a2', name: 'عمر', phone: '0922'),
        ];
      await tester.pumpWidget(MaterialApp(home: FamilyScreen(isFamilyAccount: false, repository: fake)));
      await tester.pumpAndSettle();
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      expect(find.text('اكتملت مقاعد العائلة'), findsOneWidget);
    });

    testWidgets('a family account sees the holder and no add button', (tester) async {
      await tester.pumpWidget(MaterialApp(home: FamilyScreen(isFamilyAccount: true, repository: _Fake())));
      await tester.pumpAndSettle();
      expect(find.textContaining('سامر'), findsWidgets);
      expect(find.byType(FilledButton), findsNothing);
    });
  });
}

class _Failing extends _Fake {
  @override
  Future<FamilyOverview> loadOverview() async => throw JovxApiException('NETWORK_ERROR');
}
