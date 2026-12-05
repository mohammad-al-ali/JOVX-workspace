import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/member_session_identity.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/ads/data/ads_repository.dart';

String _token(String user, {int version = 1}) {
  String part(Map<String, Object> value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({
    'iss': 'https://test.example/auth/v1',
    'sub': user,
    'version': version,
  })}.signature';
}

StoredSession _session(String user, {int version = 1}) => StoredSession(
      accessToken: _token(user, version: version),
      refreshToken: 'test-refresh-$user-$version',
      expiresAt: 2000000000,
    );

Map<String, dynamic> _ad(String id) => {
      'decision_id': id,
      'campaign_id': 'campaign-$id',
      'creative_id': 'creative-$id',
      'placement_code': 'home',
      'title': 'Test $id',
    };

http.Response _json(Map<String, dynamic> data, [int status = 200]) =>
    http.Response(jsonEncode(data), status,
        headers: {'content-type': 'application/json'});

AdsRepository _repository(
  Future<http.Response> Function(http.Request) handler, {
  Duration timeout = const Duration(seconds: 15),
}) {
  final sessions = SessionStore();
  return AdsRepository(
    sessions: sessions,
    api: JovxApi(
      client: MockClient(handler),
      sessions: sessions,
      requestTimeout: timeout,
    ),
  );
}

void main() {
  final manager = SessionManager.instance;
  setUp(manager.clearMember);
  tearDown(manager.clearMember);

  test('cache identity is not a credential or authorization decision', () {
    expect(memberCacheIdentity('malformed'), isNull);
    expect(memberCacheIdentity(_token('member-a')),
        memberCacheIdentity(_token('member-a', version: 2)));
    expect(memberCacheIdentity(_token('member-a')),
        isNot(memberCacheIdentity(_token('member-b'))));
  });

  test('identity epoch changes on account switch but not token refresh', () {
    manager.setMember(_session('member-a'));
    final epoch = manager.memberIdentityEpoch;
    final generation = manager.memberGeneration;
    manager.setMember(_session('member-a', version: 2));
    expect(manager.memberIdentityEpoch, epoch);
    expect(manager.memberGeneration, generation);
    manager.setMember(_session('member-b'));
    expect(manager.memberIdentityEpoch, epoch + 1);
    expect(manager.memberGeneration, generation);
  });

  test('carousel cache respects identity and requested limit', () async {
    final limits = <int>[];
    final repo = _repository((request) async {
      final limit = int.parse(request.url.queryParameters['limit'] ?? '1');
      limits.add(limit);
      return _json({'ads': [
        for (var i = 0; i < limit; i++) _ad('ad-${limits.length}-$i'),
      ]});
    });
    manager.setMember(_session('member-a'));
    expect((await repo.decideMany(placement: 'home', limit: 2)).length, 2);
    expect((await repo.decideMany(placement: 'home', limit: 5)).length, 5);
    expect((await repo.decideMany(placement: 'home', limit: 2)).length, 2);
    manager.setMember(_session('member-b'));
    expect((await repo.decideMany(placement: 'home', limit: 2)).length, 2);
    expect(limits, [2, 5, 2]);
  });

  test('completed reward response is rejected after identity switch',
      () async {
    manager.setMember(_session('member-a'));
    final pending = Completer<http.Response>();
    final repo = _repository((request) => pending.future);
    final completion = repo.completeRewarded('test-view');
    await Future<void>.delayed(Duration.zero);
    manager.setMember(_session('member-b'));
    pending.complete(_json({
      'points_awarded': 2,
      'balance': 100,
      'already_rewarded': false,
    }));
    await expectLater(completion, throwsA(
      isA<JovxApiException>().having((e) => e.code, 'code',
          'MEMBER_SESSION_CHANGED'),
    ));
  });
}
