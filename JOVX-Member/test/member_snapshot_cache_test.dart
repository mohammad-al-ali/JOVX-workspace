import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/storage/member_snapshot_cache.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';

StoredSession session(String user) {
  String part(Map<String, Object> data) =>
      base64Url.encode(utf8.encode(jsonEncode(data))).replaceAll('=', '');
  return StoredSession(
    accessToken: '${part({'alg': 'HS256'})}.${part({'sub': user, 'iss': 'test'})}.sig',
    refreshToken: 'test',
  );
}

void main() {
  final manager = SessionManager.instance;
  setUp(manager.clearMember);
  tearDown(manager.clearMember);

  test('concurrent refreshes share one fetch and retain display snapshot', () async {
    manager.setMember(session('a'));
    final cache = MemberSnapshotCache<int>();
    final pending = Completer<int>();
    var calls = 0;
    final first = cache.refresh(() { calls++; return pending.future; });
    final second = cache.refresh(() async { calls++; return 99; });
    pending.complete(7);
    expect(await first, 7);
    expect(await second, 7);
    expect(calls, 1);
    expect(cache.snapshot, 7);
    await expectLater(cache.refresh(() async => throw StateError('offline')), throwsStateError);
    expect(cache.snapshot, 7);
  });

  test('old responses cannot overwrite another account or a new login epoch', () async {
    manager.setMember(session('a'));
    final cache = MemberSnapshotCache<int>();
    final pending = Completer<int>();
    final old = cache.refresh(() => pending.future);
    manager.setMember(session('b'));
    expect(cache.snapshot, isNull);
    await cache.refresh(() async => 2);
    pending.complete(1);
    await old;
    expect(cache.snapshot, 2);
    manager.clearMember();
    manager.setMember(session('b'));
    expect(cache.snapshot, isNull);
  });
}
