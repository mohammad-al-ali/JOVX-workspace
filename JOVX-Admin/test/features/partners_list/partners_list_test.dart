import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_registration/domain/partner_registration.dart';
import 'package:jovx_admin_flutter/features/partners_list/data/api_partners_list_repository.dart';
import 'package:jovx_admin_flutter/features/partners_list/domain/partners_list.dart';
import 'package:jovx_admin_flutter/features/partners_list/presentation/partners_list_controller.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

class _Server implements HttpClientAdapter {
  ResponseBody Function(RequestOptions request) respond = (_) => _json(200, []);
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    requests.add(options);
    return respond(options);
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

Map<String, Object?> _row(String id, {String status = 'ACTIVE', List<String> stores = const ['Store'], String owner = 'Owner'}) => {
  'partnerId': id,
  'accountId': 'a-$id',
  'ownerName': owner,
  'phone': '+963944000000',
  'status': status,
  'minimumDiscountPercent': 10,
  'storeNames': stores,
  'storeCount': stores.length,
  'tier': 'REGULAR',
  'pointsPercent': 0,
};

class _FakeList implements PartnersListRepository {
  final calls = <String>[];
  List<ListedPartner> items = [];
  Completer<PartnersPage>? gate;
  Object? failWith;

  @override
  Future<PartnersPage> page({String query = '', PartnerStatus? status, int offset = 0, int limit = 25}) {
    calls.add('$query|${status?.wire ?? ''}|$offset|$limit');
    if (failWith != null) return Future.error(failWith!);
    if (gate != null) return gate!.future;
    final shown = items.where((p) => status == null || p.status == status).toList();
    return Future.value(PartnersPage(shown.skip(offset).take(limit).toList(), hasMore: shown.length > offset + limit));
  }
}

class _FakeRegistration implements PartnerRegistrationRepository {
  final activated = <String>[];
  PartnerRegistrationException? failWith;
  Completer<void>? gate;

  @override
  Future<void> activate(String partnerId) async {
    activated.add(partnerId);
    if (gate != null) await gate!.future;
    if (failWith != null) throw failWith!;
  }

  @override
  Future<RegistrationOptions> options() async => throw UnimplementedError();
  @override
  Future<String> register(NewPartner partner) async => throw UnimplementedError();
}

ListedPartner _p(String id, PartnerStatus status) => ListedPartner(id: id, name: 'P$id', status: status);

void main() {
  group('ApiPartnersListRepository', () {
    late _Server server;
    late ApiPartnersListRepository repository;

    setUp(() {
      server = _Server();
      final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())..httpClientAdapter = server;
      repository = ApiPartnersListRepository(JovxApi(dio));
    });

    test('sends search, status and offset; asks one extra row to know about the next page', () async {
      server.respond = (_) => _json(200, [_row('1'), _row('2'), _row('3')]);
      final page = await repository.page(query: ' bakery ', status: PartnerStatus.pending, offset: 50, limit: 2);
      final request = server.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.path, '/api/v1/admin/partners');
      expect(request.uri.queryParameters, {'q': 'bakery', 'status': 'PENDING', 'offset': '50', 'limit': '3'});
      expect(page.items.map((p) => p.id), ['1', '2']);
      expect(page.hasMore, isTrue);
    });

    test('omits empty filters and reports the last page', () async {
      server.respond = (_) => _json(200, [_row('1')]);
      final page = await repository.page();
      expect(server.requests.single.uri.queryParameters.containsKey('q'), isFalse);
      expect(server.requests.single.uri.queryParameters.containsKey('status'), isFalse);
      expect(page.hasMore, isFalse);
    });

    test('maps a row: store name first, owner as fallback, status, discount', () async {
      server.respond = (_) => _json(200, [
        _row('1', status: 'PENDING', stores: ['  Bakery ', 'Other']),
        _row('2', stores: const [], owner: 'Layla'),
      ]);
      final page = await repository.page();
      expect(page.items[0].name, 'Bakery');
      expect(page.items[0].status, PartnerStatus.pending);
      expect(page.items[0].storeCount, 2);
      expect(page.items[0].discountPercent, 10);
      expect(page.items[1].name, 'Layla');
    });

    test('maps the partner contact phone, null while none is set', () async {
      server.respond = (_) => _json(200, [
        {..._row('1'), 'partnerContactPhone': ' +963955111222 '},
        _row('2'),
      ]);
      final page = await repository.page();
      expect(page.items[0].contactPhone, '+963955111222');
      expect(page.items[1].contactPhone, isNull);
    });

    test('failures keep their reason', () async {
      Future<PartnersListFailure> reasonFor(int status) async {
        server.respond = (_) => _json(status, {'code': 'X', 'status': status});
        try {
          await repository.page();
        } on PartnersListException catch (e) {
          return e.reason;
        }
        fail('expected an exception');
      }

      expect(await reasonFor(403), PartnersListFailure.forbidden);
      expect(await reasonFor(500), PartnersListFailure.unknown);
    });
  });

  group('PartnersListController', () {
    late _FakeList list;
    late _FakeRegistration registration;
    late PartnersListController controller;

    setUp(() {
      list = _FakeList()..items = [_p('1', PartnerStatus.pending), _p('2', PartnerStatus.active), _p('3', PartnerStatus.pending)];
      registration = _FakeRegistration();
      controller = PartnersListController(list, registration, pageSize: 2);
    });

    test('loads the first page and pages forward and back', () async {
      await controller.load();
      expect(controller.items.map((p) => p.id), ['1', '2']);
      expect(controller.hasMore, isTrue);
      await controller.nextPage();
      expect(controller.page, 2);
      expect(controller.items.map((p) => p.id), ['3']);
      expect(controller.hasMore, isFalse);
      await controller.nextPage();
      expect(controller.page, 2);
      await controller.previousPage();
      expect(controller.items.map((p) => p.id), ['1', '2']);
    });

    test('a filter or a search goes back to page one', () async {
      await controller.load();
      await controller.nextPage();
      await controller.filterByStatus(PartnerStatus.pending);
      expect(controller.page, 1);
      expect(list.calls.last, '|PENDING|0|2');
      await controller.search(' x ');
      expect(list.calls.last, 'x|PENDING|0|2');
    });

    test('a failed load shows its reason and no rows, retry recovers', () async {
      list.failWith = const PartnersListException(PartnersListFailure.network);
      await controller.load();
      expect(controller.failure, PartnersListFailure.network);
      expect(controller.items, isEmpty);
      list.failWith = null;
      await controller.load();
      expect(controller.failure, isNull);
      expect(controller.items, isNotEmpty);
    });

    test('only the newest answer is kept', () async {
      final first = Completer<PartnersPage>();
      list.gate = first;
      final slow = controller.load();
      list.gate = null;
      await controller.search('new');
      first.complete(PartnersPage([_p('old', PartnerStatus.active)]));
      await slow;
      expect(controller.items.any((p) => p.id == 'old'), isFalse);
      expect(controller.loading, isFalse);
    });

    test('a saved contact phone shows in its row at once, and clearing it empties it', () async {
      await controller.load();
      controller.contactPhoneChanged('1', '+963955111222');
      expect(controller.items.first.contactPhone, '+963955111222');
      expect(controller.items.last.contactPhone, isNull);
      controller.contactPhoneChanged('1', null);
      expect(controller.items.first.contactPhone, isNull);
    });

    test('activating a pending partner calls the server once and reloads', () async {
      await controller.load();
      expect(await controller.activate('1'), isNull);
      expect(registration.activated, ['1']);
      expect(list.calls.length, 2);
    });

    test('activation is idempotent: a second tap while running, or on an active row, does nothing', () async {
      await controller.load();
      registration.gate = Completer<void>();
      final first = controller.activate('1');
      expect(controller.isActivating('1'), isTrue);
      expect(await controller.activate('1'), isNull);
      registration.gate!.complete();
      await first;
      expect(registration.activated, ['1']);
      // The reloaded list still has the partner as pending in this fake; mark it active.
      list.items = [_p('1', PartnerStatus.active), _p('2', PartnerStatus.active)];
      await controller.load();
      expect(await controller.activate('1'), isNull);
      expect(registration.activated, ['1']);
      expect(controller.isActivating('1'), isFalse);
    });

    test('a refused activation returns the reason and leaves the row pending', () async {
      await controller.load();
      registration.failWith = const PartnerRegistrationException(PartnerRegistrationFailure.forbidden);
      expect(await controller.activate('1'), PartnerRegistrationFailure.forbidden);
      expect(controller.items.first.status, PartnerStatus.pending);
      expect(controller.isActivating('1'), isFalse);
      registration.failWith = null;
      expect(await controller.activate('1'), isNull);
    });
  });
}
