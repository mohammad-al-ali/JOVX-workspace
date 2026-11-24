import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/member_session_identity.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/ads/data/ads_repository.dart';
import 'package:jovx_flutter_clean/features/ads/domain/ad_models.dart';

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

JovxAd _model(String id) => JovxAd.fromJson(_ad(id));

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

  test('single-ad cache never crosses accounts or logout', () async {
    var requests = 0;
    final repo = _repository((request) async {
      requests++;
      return _json({'ad': _ad('ad-$requests')});
    });
    manager.setMember(_session('member-a'));
    expect((await repo.decide(placement: 'home'))!.decisionId, 'ad-1');
    expect((await repo.decide(placement: 'home'))!.decisionId, 'ad-1');
    manager.setMember(_session('member-b'));
    expect((await repo.decide(placement: 'home'))!.decisionId, 'ad-2');
    manager.clearMember();
    expect(await repo.decide(placement: 'home'), isNull);
    manager.setMember(_session('member-a'));
    expect((await repo.decide(placement: 'home'))!.decisionId, 'ad-3');
    expect(requests, 3);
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

  test('late response is discarded after A to B to A switch', () async {
    final pending = Completer<http.Response>();
    var requests = 0;
    final repo = _repository((request) {
      requests++;
      if (requests == 1) return pending.future;
      return Future.value(_json({'ad': _ad('fresh-$requests')}));
    });
    manager.setMember(_session('member-a'));
    final stale = repo.decide(placement: 'home', force: true);
    await Future<void>.delayed(Duration.zero);
    manager.setMember(_session('member-b'));
    manager.setMember(_session('member-a'));
    pending.complete(_json({'ad': _ad('stale')}));
    expect(await stale, isNull);
    expect((await repo.decide(placement: 'home'))!.decisionId, 'fresh-2');
  });

  test('missing session cannot mark an impression as delivered', () async {
    var requests = 0;
    final repo = _repository((request) async {
      requests++;
      return _json({'ok': true});
    });
    await repo.track(_model('ad-1'), 'impression');
    expect(requests, 0);
    manager.setMember(_session('member-a'));
    await repo.track(_model('ad-1'), 'impression');
    await repo.track(_model('ad-1'), 'impression');
    expect(requests, 1);
  });

  test('concurrent impressions share one request', () async {
    manager.setMember(_session('member-a'));
    final pending = Completer<http.Response>();
    final ids = <String>[];
    final repo = _repository((request) {
      ids.add(jsonDecode(request.body)['event_id'] as String);
      return pending.future;
    });
    final first = repo.track(_model('ad-1'), 'impression');
    final second = repo.track(_model('ad-1'), 'impression');
    await Future<void>.delayed(Duration.zero);
    expect(ids.length, 1);
    pending.complete(_json({'ok': true}));
    await Future.wait([first, second]);
    await repo.track(_model('ad-1'), 'impression');
    expect(ids.length, 1);
  });

  test('failed impression retries the same idempotency event ID', () async {
    manager.setMember(_session('member-a'));
    final ids = <String>[];
    var requests = 0;
    final repo = _repository((request) async {
      requests++;
      ids.add(jsonDecode(request.body)['event_id'] as String);
      if (requests == 1) return _json({'error': 'NETWORK_ERROR'}, 500);
      return _json({'ok': true, 'deduplicated': true});
    });
    await expectLater(repo.track(_model('ad-1'), 'impression'),
        throwsA(isA<JovxApiException>()));
    await repo.track(_model('ad-1'), 'impression');
    await repo.track(_model('ad-1'), 'impression');
    expect(ids.length, 2);
    expect(ids[0], ids[1]);
  });

  test('timeout retry preserves the original event ID', () async {
    manager.setMember(_session('member-a'));
    final pending = Completer<http.Response>();
    final ids = <String>[];
    final repo = _repository((request) {
      ids.add(jsonDecode(request.body)['event_id'] as String);
      if (ids.length == 1) return pending.future;
      return Future.value(_json({'ok': true, 'deduplicated': true}));
    }, timeout: const Duration(milliseconds: 20));
    await expectLater(repo.track(_model('ad-1'), 'impression'),
        throwsA(isA<JovxApiException>()));
    await repo.track(_model('ad-1'), 'impression');
    pending.complete(_json({'ok': true}));
    expect(ids.length, 2);
    expect(ids[0], ids[1]);
  });
  test('pending impression is rejected after identity switch', () async {
    manager.setMember(_session('member-a'));
    final pending = Completer<http.Response>();
    final ids = <String>[];
    final repo = _repository((request) {
      ids.add(jsonDecode(request.body)['event_id'] as String);
      if (ids.length == 1) return pending.future;
      return Future.value(_json({'ok': true}));
    });
    final old = repo.track(_model('ad-1'), 'impression');
    await Future<void>.delayed(Duration.zero);
    manager.setMember(_session('member-b'));
    await repo.track(_model('ad-1'), 'impression');
    pending.complete(_json({'ok': true}));
    await expectLater(old, throwsA(isA<JovxApiException>()));
    await repo.track(_model('ad-1'), 'impression');
    expect(ids.length, 2);
    expect(ids[0], isNot(ids[1]));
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

  test('non-impression events retain independent identifiers', () async {
    manager.setMember(_session('member-a'));
    final ids = <String>[];
    final repo = _repository((request) async {
      ids.add(jsonDecode(request.body)['event_id'] as String);
      return _json({'ok': true});
    });
    await repo.track(_model('ad-1'), 'click');
    await repo.track(_model('ad-1'), 'click');
    expect(ids.length, 2);
    expect(ids[0], isNot(ids[1]));
  });
}
