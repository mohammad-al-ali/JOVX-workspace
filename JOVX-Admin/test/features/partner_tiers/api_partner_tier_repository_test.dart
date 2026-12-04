import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_admin_flutter/features/partner_tiers/data/api_partner_tier_repository.dart';
import 'package:jovx_admin_flutter/features/partner_tiers/domain/partner_tiers.dart';

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final requests = <RequestOptions>[];
  final bodies = <Object?>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    bodies.add(
      options.data is String ? jsonDecode(options.data as String) : options.data,
    );
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

Map<String, Object?> _row(String id, {String? tier, String? until}) => {
  'partnerId': id,
  'ownerName': 'owner $id',
  'status': 'ACTIVE',
  'storeNames': ['store $id'],
  'storeCount': 1,
  'tier': ?tier,
  'tierExpiresOn': ?until,
};

void main() {
  late _Server server;
  late ApiPartnerTierRepository repository;

  void serve(ResponseBody Function(RequestOptions) respond) {
    server = _Server(respond);
    // The shared client drops null values, as the app's Dio does.
    final dio = createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())
      ..httpClientAdapter = server;
    repository = ApiPartnerTierRepository(JovxApi(dio));
  }

  test('reads every page and the tier of each partner', () async {
    serve((options) {
      final offset = options.queryParameters['offset'] as int;
      if (offset == 0) {
        return _json(200, [
          for (var i = 0; i < ApiPartnerTierRepository.pageSize; i++)
            _row('p$i', tier: i == 0 ? 'GOLD' : 'REGULAR', until: i == 0 ? '2027-03-31' : null),
        ]);
      }
      return _json(200, [
        {..._row('last'), 'storeNames': <String>[], 'tierExpiresOn': null, 'status': 'TERMINATED'},
      ]);
    });
    final partners = await repository.partners();
    expect(partners, hasLength(ApiPartnerTierRepository.pageSize + 1));
    expect(server.requests, hasLength(2));
    final gold = partners.first;
    expect(gold.name, 'store p0');
    expect(gold.tier, PartnerTierLevel.gold);
    expect(gold.expiresOn, DateTime(2027, 3, 31));
    final last = partners.last;
    expect(last.name, 'owner last');
    expect(last.tier, PartnerTierLevel.regular);
    expect(last.expiresOn, isNull);
    expect(last.terminated, isTrue);
  });

  test('a tier is sent with its last day; regular is sent without', () async {
    serve((_) => ResponseBody.fromString('', 204));
    await repository.setTier('p1', PartnerTierLevel.silver, expiresOn: DateTime(2027, 1, 5));
    await repository.setTier('p1', PartnerTierLevel.regular, expiresOn: DateTime(2027, 1, 5));
    expect(server.requests.first.path, '/api/v1/admin/partners/p1/tier');
    expect(server.requests.first.method, 'PUT');
    expect(server.bodies.first, {'tier': 'SILVER', 'expiresOn': '2027-01-05'});
    expect(server.bodies.last, {'tier': 'REGULAR'});
  });

  test('the server refusals are told apart', () async {
    Future<TierChangeFailure> refusal(int status, String code) async {
      serve((_) => _json(status, {'code': code}));
      try {
        await repository.setTier('p1', PartnerTierLevel.gold, expiresOn: DateTime(2040));
      } on TierChangeException catch (e) {
        return e.reason;
      }
      fail('no refusal');
    }

    expect(await refusal(400, 'INVALID_TIER_EXPIRY'), TierChangeFailure.invalidExpiry);
    expect(await refusal(404, 'PARTNER_NOT_FOUND'), TierChangeFailure.partnerNotFound);
    expect(await refusal(409, 'PARTNER_TERMINATED'), TierChangeFailure.partnerTerminated);
    expect(await refusal(403, 'FORBIDDEN'), TierChangeFailure.forbidden);
  });
}

class _NoTokens implements TokenStore {
  @override
  Future<AuthTokens?> read() async => null;
  @override
  Future<void> write(AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}
