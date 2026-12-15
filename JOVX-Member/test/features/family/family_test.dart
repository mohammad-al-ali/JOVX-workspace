import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/localization/jovx_family_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_brand_panel.dart';
import 'package:jovx_flutter_clean/features/family/data/api_family_repository.dart';
import 'package:jovx_flutter_clean/features/family/domain/family_repository.dart';
import 'package:jovx_flutter_clean/features/family/presentation/family_controller.dart';
import 'package:jovx_flutter_clean/features/family/presentation/family_screen.dart';
import 'package:jovx_flutter_clean/features/family/presentation/family_widgets.dart';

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
  _Fake({this.slots = 2});

  final int slots;
  final created = <Map<String, String>>[];
  final resets = <String>[];
  final removed = <String>[];
  Object? createFailure;

  /// Held open, [create] answers only once this completes.
  Completer<void>? createGate;

  /// Held open, [loadOverview] answers only once this completes.
  Completer<void>? overviewGate;
  Object? overviewFailure;
  int overviews = 0;
  var accounts = <FamilyAccount>[];

  @override
  Future<FamilyOverview> loadOverview() async {
    overviews++;
    await overviewGate?.future;
    final failure = overviewFailure;
    if (failure != null) throw failure;
    return FamilyOverview(slots: slots, used: accounts.length, accounts: accounts);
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

  /// Like the server, the answer carries the phone in its stored form, whatever was typed.
  @override
  Future<FamilyAccount> create({
    required String requestId,
    required String name,
    required String phone,
    required String pin,
  }) async {
    created.add({'requestId': requestId, 'name': name, 'phone': phone});
    await createGate?.future;
    final failure = createFailure;
    if (failure != null) throw failure;
    final stored = phone == '0987654321' ? '+963987654321' : phone;
    final account = FamilyAccount(id: 'a${accounts.length}', name: name, phone: stored);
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
      expect((await controller.add(name: 'ليلى', phone: '0911', pin: '123456')).code, 'NETWORK_ERROR');
      expect((await controller.add(name: 'ليلى', phone: '0911', pin: '123456')).code, 'NETWORK_ERROR');
      expect((await controller.add(name: 'ليلى', phone: '0922', pin: '123456')).code, 'NETWORK_ERROR');
      expect(fake.created[0]['requestId'], fake.created[1]['requestId']);
      expect(fake.created[2]['requestId'], isNot(fake.created[0]['requestId']));
      expect(fake.created[0]['requestId'], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    });

    test('a request id the server will not take again is replaced on the next try', () async {
      final fake = _Fake()..createFailure = JovxApiException('REQUEST_ID_REUSED');
      final controller = FamilyController(repository: fake, isFamilyAccount: false, random: Random(1));
      expect((await controller.add(name: 'ليلى', phone: '0911', pin: '482917')).code, 'REQUEST_ID_REUSED');
      await controller.add(name: 'ليلى', phone: '0911', pin: '482917');
      expect(fake.created[1]['requestId'], isNot(fake.created[0]['requestId']));
    });

    test('a created account is listed and removal frees the seat', () async {
      final fake = _Fake();
      final controller = FamilyController(repository: fake, isFamilyAccount: false);
      await controller.load();
      expect(controller.overview!.used, 0);
      final added = await controller.add(name: 'ليلى', phone: '0911', pin: '123456');
      expect(added.code, isNull);
      expect(added.account!.name, 'ليلى');
      expect(controller.overview!.accounts.single.name, 'ليلى');
      expect(await controller.remove('a0'), isNull);
      expect(controller.overview!.used, 0);
      expect(fake.removed, ['a0']);
    });

    test('an added account is on the list before the reload answers', () async {
      final fake = _Fake();
      final controller = FamilyController(repository: fake, isFamilyAccount: false);
      await controller.load();
      final gate = fake.overviewGate = Completer<void>();
      final added = await controller.add(name: 'ليلى', phone: '0987654321', pin: '482917');
      // The answer is back and the reload is still waiting on the server.
      expect(added.account!.phone, '+963987654321');
      expect(controller.busy, isFalse);
      expect(controller.overview!.used, 1);
      expect(controller.overview!.accounts.single.phone, '+963987654321');
      gate.complete();
      await pumpEventQueue();
      expect(controller.overview!.accounts.single.name, 'ليلى');
    });

    test('a removed account leaves the list before the reload answers', () async {
      final fake = _Fake()..accounts = [const FamilyAccount(id: 'a1', name: 'ليلى', phone: '0911')];
      final controller = FamilyController(repository: fake, isFamilyAccount: false);
      await controller.load();
      fake.overviewGate = Completer<void>();
      expect(await controller.remove('a1'), isNull);
      expect(controller.overview!.accounts, isEmpty);
      expect(controller.overview!.used, 0);
      fake.overviewGate!.complete();
    });

    test('a reload that fails after a change keeps the change and shows no error', () async {
      final fake = _Fake();
      final controller = FamilyController(repository: fake, isFamilyAccount: false);
      await controller.load();
      fake.overviewFailure = JovxApiException('NETWORK_ERROR');
      await controller.add(name: 'ليلى', phone: '0911', pin: '482917');
      await pumpEventQueue();
      expect(controller.overview!.accounts.single.name, 'ليلى');
      expect(controller.loadError, isNull);
    });

    test('a change made during a refresh still lets the refresh end', () async {
      final fake = _Fake()..accounts = [const FamilyAccount(id: 'a1', name: 'ليلى', phone: '0911')];
      final controller = FamilyController(repository: fake, isFamilyAccount: false);
      await controller.load();
      final gate = fake.overviewGate = Completer<void>();
      final refresh = controller.load(refresh: true);
      expect(controller.refreshing, isTrue);
      await controller.remove('a1');
      gate.complete();
      await refresh;
      await pumpEventQueue();
      expect(controller.refreshing, isFalse);
      expect(controller.overview!.accounts, isEmpty);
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
    /// A phone-sized screen, tall enough to show the whole page.
    Future<void> open(WidgetTester tester, Widget screen) async {
      tester.view.physicalSize = const Size(1080, 3300);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Directionality(textDirection: TextDirection.rtl, child: screen),
      ));
      await tester.pumpAndSettle();
    }

    Future<void> fill(WidgetTester tester, {String name = 'سارة', String phone = '0987654321', String pin = '482917'}) async {
      await tester.enterText(find.byKey(const Key('family-add-name')), name);
      await tester.enterText(find.byKey(const Key('family-add-phone')), phone);
      await tester.enterText(find.byKey(const Key('family-add-pin')), pin);
    }

    testWidgets('the head is the shared green head, with no app bar', (tester) async {
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: _Fake()));
      expect(find.byKey(const Key('family-head')), findsOneWidget);
      expect(find.byType(JovxBrandTopPanel), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text(JovxFamilyStrings.title), findsOneWidget);
    });

    testWidgets('the holder sees each phone in the international form and the seats left', (tester) async {
      final fake = _Fake(slots: 4)..accounts = [const FamilyAccount(id: 'a1', name: 'ليلى', phone: '+963911000111')];
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: fake));
      expect(find.text('ليلى'), findsOneWidget);
      expect(find.text('+963 911 000 111'), findsOneWidget);
      expect(find.text(JovxFamilyStrings.seatsLeft(1, 4)), findsOneWidget);
      expect(find.byType(PopupMenuButton<bool>), findsNothing);
    });

    testWidgets('the holder removes an account with its visible button, after confirming', (tester) async {
      final fake = _Fake()..accounts = [const FamilyAccount(id: 'a1', name: 'ليلى', phone: '0911')];
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: fake));
      await tester.tap(find.byKey(const Key('family-remove-a1')));
      await tester.pumpAndSettle();
      expect(fake.removed, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, JovxFamilyStrings.removeAction));
      await tester.pumpAndSettle();
      expect(fake.removed, ['a1']);
      expect(find.text('ليلى'), findsNothing);
    });

    testWidgets('a new PIN is given from the visible button, and the dialog says what it does', (tester) async {
      final fake = _Fake()..accounts = [const FamilyAccount(id: 'a1', name: 'ليلى', phone: '0911')];
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: fake));
      await tester.tap(find.byKey(const Key('family-reset-a1')));
      await tester.pumpAndSettle();
      expect(find.text(JovxFamilyStrings.resetNote), findsOneWidget);
      await tester.enterText(find.byKey(const Key('family-reset-pin')), '482917');
      await tester.tap(find.widgetWithText(FilledButton, JovxFamilyStrings.save));
      await tester.pumpAndSettle();
      expect(fake.resets, ['a1']);
    });

    testWidgets('with every seat taken no free seat is listed and the reason is written', (tester) async {
      final fake = _Fake()
        ..accounts = [
          const FamilyAccount(id: 'a1', name: 'ليلى', phone: '0911'),
          const FamilyAccount(id: 'a2', name: 'عمر', phone: '0922'),
        ];
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: fake));
      expect(find.byType(FamilyFreeSeatCard), findsNothing);
      expect(find.text(JovxFamilyStrings.seatsFull), findsOneWidget);
    });

    testWidgets('each free seat is a card after the members, and any of them opens the form', (tester) async {
      final fake = _Fake(slots: 3)..accounts = [const FamilyAccount(id: 'a1', name: 'ليلى', phone: '0911')];
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: fake));
      final seats = find.byType(FamilyFreeSeatCard);
      expect(seats, findsNWidgets(2));
      expect(tester.getTopLeft(seats.first).dy, greaterThanOrEqualTo(tester.getBottomLeft(find.byType(FamilyAccountCard)).dy));
      expect(find.byKey(const Key('family-add-blocked')), findsNothing);
      await tester.tap(seats.last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('family-add-submit')), findsOneWidget);
    });

    testWidgets('a plan with many free seats lists four; the seats line has the real number', (tester) async {
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: _Fake(slots: 9)));
      expect(find.byType(FamilyFreeSeatCard), findsNWidgets(4));
      expect(find.text(JovxFamilyStrings.seatsLeft(0, 9)), findsOneWidget);
      expect(find.text(JovxFamilyStrings.emptyBody), findsOneWidget);
    });

    testWidgets('the head is short, and the page fits a small phone with large text', (tester) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final fake = _Fake(slots: 3)
        ..accounts = [const FamilyAccount(id: 'a1', name: 'اسم طويل جداً لفرد من أفراد العائلة', phone: '+963911000111')];
      Widget page(double scale) => MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(textDirection: TextDirection.rtl, child: child!),
        ),
        home: FamilyScreen(isFamilyAccount: false, memberNumber: 'JVX-000001', repository: fake),
      );
      await tester.pumpWidget(page(1));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byKey(const Key('family-head'))).height, lessThan(230));
      for (final scale in [1.3, 2.0]) {
        tester.view.physicalSize = const Size(640, 1400);
        await tester.pumpWidget(page(scale));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'text scale $scale');
      }
    });

    testWidgets('a plan without family seats says so and lists no free seat', (tester) async {
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: _Fake(slots: 0)));
      expect(find.byType(FamilyFreeSeatCard), findsNothing);
      expect(find.text(JovxFamilyStrings.noSeats), findsOneWidget);
      expect(find.byKey(const Key('family-seats')), findsNothing);
    });

    testWidgets('a family account sees the holder and no add button', (tester) async {
      await open(tester, FamilyScreen(isFamilyAccount: true, repository: _Fake()));
      expect(find.textContaining('سامر'), findsWidgets);
      expect(find.byKey(const Key('family-head')), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.byType(FamilyFreeSeatCard), findsNothing);
    });

    testWidgets('adding shows the stored phone and the chosen PIN, and the PIN is gone once closed', (tester) async {
      final fake = _Fake();
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: fake));
      await tester.tap(find.byKey(const Key('family-add')));
      await tester.pumpAndSettle();
      expect(find.text(JovxFamilyStrings.phoneHelp), findsOneWidget);
      await fill(tester);
      await tester.tap(find.byKey(const Key('family-add-submit')));
      await tester.pumpAndSettle();

      // What was typed goes to the server untouched; what it stored is what is shown.
      expect(fake.created.single['phone'], '0987654321');
      expect(find.text(JovxFamilyStrings.createdTitle('سارة')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('family-created-phone'))).data, '+963 987 654 321');
      expect(tester.widget<Text>(find.byKey(const Key('family-created-pin'))).data, '482917');
      expect(find.text(JovxFamilyStrings.createdNote), findsOneWidget);

      await tester.tap(find.byKey(const Key('family-created-done')));
      await tester.pumpAndSettle();
      expect(find.text('482917'), findsNothing);
      expect(find.text('سارة'), findsOneWidget);
      expect(find.text('+963 987 654 321'), findsOneWidget);
      expect(find.text(JovxFamilyStrings.seatsLeft(1, 2)), findsOneWidget);
    });

    testWidgets('while the account is being created the form shows it and cannot be closed', (tester) async {
      final fake = _Fake();
      final gate = fake.createGate = Completer<void>();
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: fake));
      await tester.tap(find.byKey(const Key('family-add')));
      await tester.pumpAndSettle();
      await fill(tester);
      await tester.tap(find.byKey(const Key('family-add-submit')));
      await tester.pump();

      expect(find.byKey(const Key('family-add-progress')), findsOneWidget);
      expect(find.text(JovxFamilyStrings.creating), findsWidgets);
      expect(tester.widget<FilledButton>(find.byKey(const Key('family-add-submit'))).onPressed, isNull);
      // Neither the dimmed area above the form nor the back button closes it.
      await tester.tapAt(const Offset(20, 20));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('family-add-progress')), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('family-created-phone')), findsOneWidget);
    });

    testWidgets('the list has the new account as soon as the server answers, before the reload', (tester) async {
      final fake = _Fake();
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: fake));
      fake.overviewGate = Completer<void>();
      await tester.tap(find.byKey(const Key('family-add')));
      await tester.pumpAndSettle();
      await fill(tester);
      await tester.tap(find.byKey(const Key('family-add-submit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('family-created-phone')), findsOneWidget);
      await tester.tap(find.byKey(const Key('family-created-done')));
      await tester.pumpAndSettle();
      expect(find.text('سارة'), findsOneWidget);
      fake.overviewGate!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('a weak PIN is explained under the PIN field', (tester) async {
      final fake = _Fake()..createFailure = JovxApiException('PIN_TOO_WEAK');
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: fake));
      await tester.tap(find.byKey(const Key('family-add')));
      await tester.pumpAndSettle();
      await fill(tester, pin: '123456');
      await tester.tap(find.byKey(const Key('family-add-submit')));
      await tester.pumpAndSettle();
      expect(find.text(JovxFamilyStrings.error('PIN_TOO_WEAK')), findsOneWidget);
      expect(find.text(JovxFamilyStrings.error('UNKNOWN')), findsNothing);
      expect(find.byKey(const Key('family-created-phone')), findsNothing);
    });

    testWidgets('a phone the server refuses is explained under the phone field', (tester) async {
      final fake = _Fake()..createFailure = JovxApiException('PHONE_ALREADY_REGISTERED');
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: fake));
      await tester.tap(find.byKey(const Key('family-add')));
      await tester.pumpAndSettle();
      await fill(tester);
      await tester.tap(find.byKey(const Key('family-add-submit')));
      await tester.pumpAndSettle();
      expect(find.text(JovxFamilyStrings.error('PHONE_ALREADY_REGISTERED')), findsOneWidget);
      expect(find.byKey(const Key('family-add-error')), findsNothing);
    });

    testWidgets('an empty form names each missing field and sends nothing', (tester) async {
      final fake = _Fake();
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: fake));
      await tester.tap(find.byKey(const Key('family-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('family-add-submit')));
      await tester.pumpAndSettle();
      expect(find.text(JovxFamilyStrings.nameRequired), findsOneWidget);
      expect(find.text(JovxFamilyStrings.phoneRequired), findsOneWidget);
      expect(find.text(JovxFamilyStrings.pinInvalid), findsOneWidget);
      expect(fake.created, isEmpty);
    });

    testWidgets('the PIN can be shown while it is typed, and the phone field takes digits and + only', (tester) async {
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: _Fake()));
      await tester.tap(find.byKey(const Key('family-add')));
      await tester.pumpAndSettle();
      TextField pin() => tester.widget<TextField>(find.byKey(const Key('family-add-pin')));
      expect(pin().obscureText, isTrue);
      await tester.tap(find.byTooltip(JovxFamilyStrings.showPin));
      await tester.pump();
      expect(pin().obscureText, isFalse);

      await tester.enterText(find.byKey(const Key('family-add-phone')), '+963-987 abc 654321');
      expect(tester.widget<TextField>(find.byKey(const Key('family-add-phone'))).controller!.text, '+963987  654321');
    });

    testWidgets('coming from the card to add opens the form when a seat is free, not otherwise', (tester) async {
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: _Fake(), openAdd: true));
      expect(find.byKey(const Key('family-add-name')), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await open(tester, FamilyScreen(isFamilyAccount: false, repository: _Fake(slots: 0), openAdd: true));
      expect(find.byKey(const Key('family-add-name')), findsNothing);
    });
  });
}

class _Failing extends _Fake {
  @override
  Future<FamilyOverview> loadOverview() async => throw JovxApiException('NETWORK_ERROR');
}
