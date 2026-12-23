import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/network/member_session_token_store.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_member_presentation.dart';
import 'package:jovx_flutter_clean/features/account/data/account_repository.dart';
import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';

/// A refresh token in the shape the Spring API issues.
final _springRefresh = 'r1.${'A' * 43}';

class _Sessions extends SessionStore {
  StoredSession? stored = StoredSession(accessToken: 'access', refreshToken: _springRefresh);
  int cleared = 0;

  @override
  StoredSession? get currentMember => stored;
  @override
  int get memberGeneration => cleared;
  @override
  Future<StoredSession?> readMember() async => stored;
  @override
  Future<void> writeMember(StoredSession session, {int? expectedGeneration}) async => stored = session;
  @override
  Future<void> clearMember() async {
    stored = null;
    cleared++;
  }
}

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final calls = <String>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    calls.add('${options.method} ${options.path}');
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

Map<String, Object?> _profile({String state = 'ACTIVE', String card = 'ASSIGNED'}) => {
      'id': '7b0c2f4e-3d2a-4a53-9c1e-5a8d0d6f1a11',
      'memberNumber': 'JVX-000042',
      'name': 'عضو اختبار',
      'planName': 'ذهبية',
      'startsAt': '2026-06-01T09:00:00Z',
      'expiresAt': '2099-12-01T09:00:00Z',
      'state': state,
      'card': {'maskedCode': '•••• 1234', 'status': card},
      'canShowQr': true,
    };

void main() {
  late _Sessions sessions;

  MemberRepository repository(_Server server) {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
    return MemberRepository(sessions: sessions, memberApi: spring.JovxApi(dio));
  }

  setUp(() => sessions = _Sessions());

  test('me reads the Spring profile into the member snapshot', () async {
    final server = _Server((_) => _json(200, _profile()));
    final member = await repository(server).me();

    expect(server.calls, ['GET /api/v1/member/me']);
    expect(member.memberNumber, 'JVX-000042');
    expect(member.name, 'عضو اختبار');
    expect(member.planNameAr, 'ذهبية');
    expect(member.expiresAt, DateTime.parse('2099-12-01T09:00:00Z').toLocal());
    expect(member.membershipState, JovxMembershipState.active);
    expect(member.isPrimary, isTrue);
  });

  group('a family account', () {
    /// An access token whose claims name the FAMILY_MEMBER role, as the Spring API issues it.
    String familyToken() =>
        'h.${base64Url.encode(utf8.encode(jsonEncode({'iss': 'jovx', 'sub': 'f-1', 'role': 'FAMILY_MEMBER'}))).replaceAll('=', '')}.s';

    Map<String, Object?> familyProfile({String state = 'ACTIVE', bool canShowQr = true}) => {
          'id': '1f0c2f4e-3d2a-4a53-9c1e-5a8d0d6f1a22',
          'name': 'ابن العضو',
          'phone': '+963911111111',
          'holderName': 'عضو اختبار',
          'holderMemberNumber': 'JVX-000042',
          'planName': 'ذهبية',
          'expiresAt': '2099-12-01T09:00:00Z',
          'state': state,
          'daysRemaining': 30,
          'canShowQr': canShowQr,
        };

    setUp(() => sessions.stored = StoredSession(accessToken: familyToken(), refreshToken: _springRefresh));

    test("reads its own page instead of the card holder's profile", () async {
      final server = _Server((_) => _json(200, familyProfile()));
      final member = await repository(server).me();

      expect(server.calls, ['GET /api/v1/member/family-profile']);
      expect(member.isFamily, isTrue);
      expect(member.name, 'ابن العضو');
      expect(member.phone, '+963911111111');
      expect(member.memberNumber, 'JVX-000042', reason: "the card it uses is the holder's");
      expect(member.planNameAr, 'ذهبية');
      expect(member.daysRemaining, greaterThan(0));
      expect(member.familySlots, 0);
      expect(member.avatarUrl, isEmpty);
      expect(member.membershipState, JovxMembershipState.active);
    });

    test("the holder's term and card decide the shown status", () {
      MemberSnapshot of(Map<String, Object?> json) => memberSnapshotFromFamilyProfile(spring.FamilyProfile.fromJson(json));
      expect(of(familyProfile()).status, 'active');
      expect(of(familyProfile(state: 'EXPIRED', canShowQr: false)).status, 'expired');
      expect(of(familyProfile(canShowQr: false)).status, 'suspended');
    });

    test('the points are the member own pointsEarned, zero when the server does not say', () {
      MemberSnapshot of(Map<String, Object?> json) => memberSnapshotFromFamilyProfile(spring.FamilyProfile.fromJson(json));
      expect(of({...familyProfile(), 'pointsEarned': 120}).points, 120);
      expect(of(familyProfile()).points, 0);
    });

    test('failures surface as the codes the screens handle', () async {
      final server = _Server((_) => _json(404, {'code': 'FAMILY_ACCOUNT_NOT_FOUND', 'status': 404}));
      await expectLater(
        repository(server).me(),
        throwsA(isA<JovxApiException>().having((e) => e.code, 'code', 'FAMILY_ACCOUNT_NOT_FOUND')),
      );
    });
  });

  test('server term state and card status decide the shown status', () {
    String status(Map<String, Object?> json) => memberStatusFromProfile(spring.MemberProfile.fromJson(json));
    expect(status(_profile()), 'active');
    expect(status(_profile(state: 'EXPIRED')), 'expired');
    expect(status(_profile(card: 'SUSPENDED')), 'suspended');
    expect(status(_profile(state: 'EXPIRED', card: 'SUSPENDED')), 'suspended');
  });

  test('profile failures surface as the codes the account screens handle', () async {
    Future<String> code(_Server server) async {
      try {
        await repository(server).me();
      } on JovxApiException catch (e) {
        return e.code;
      }
      fail('expected a failure');
    }

    expect(await code(_Server((_) => _json(401, {'code': 'INVALID_TOKEN', 'status': 401}))), 'AUTH_REQUIRED');
    expect(await code(_Server((_) => _json(503, {'code': 'AUTH_UNAVAILABLE', 'status': 503}))), 'AUTH_UNAVAILABLE');
    expect(
      await code(_Server((o) => throw DioException.connectionError(requestOptions: o, reason: 'offline'))),
      'NETWORK_ERROR',
    );

    sessions.stored = null;
    final unused = _Server((_) => _json(200, _profile()));
    expect(await code(unused), 'AUTH_REQUIRED');
    expect(unused.calls, isEmpty, reason: 'no request without a session');
  });

  test('account details come from the same profile', () async {
    final server = _Server((_) => _json(200, _profile(card: 'SUSPENDED')));
    final details = await AccountRepository(sessions: sessions, members: repository(server)).loadDetails();

    expect(details.memberNumber, 'JVX-000042');
    expect(details.planName, 'ذهبية');
    expect(details.membershipStatus, 'suspended');
    expect(details.cardPublicId, '•••• 1234');
    expect(details.cardStatus, 'suspended');
    expect(details.startsAt, DateTime.parse('2026-06-01T09:00:00Z').toLocal());
    expect(details.daysRemaining, greaterThan(0));
  });

  test('contact, picture, birth date and allowances come from the profile', () async {
    final server = _Server((_) => _json(200, {
          ..._profile(),
          'phone': '+963900000000',
          'birthDate': '1995-03-12',
          'avatarUrl': 'https://images.test/avatars/a.jpg',
          'daysRemaining': 42,
          'familySlots': 3,
        }));
    final member = await repository(server).me();
    expect(member.phone, '+963900000000');
    expect(member.avatarUrl, 'https://images.test/avatars/a.jpg');
    expect(member.familySlots, 3);

    final details = await AccountRepository(sessions: sessions, members: repository(server)).loadDetails();
    expect(details.birthDate, DateTime(1995, 3, 12));
    expect(details.daysRemaining, 42);
  });

  test('a picture path from local storage is resolved against the API', () {
    expect(memberImageUrl('/api/v1/public/images/avatars/a/b.jpg', baseUrl: 'http://api.test'),
        'http://api.test/api/v1/public/images/avatars/a/b.jpg');
    expect(memberImageUrl(null), '');
  });

  test('the picture is uploaded as a multipart file and removed through the API', () async {
    final bodies = <Object?>[];
    final server = _Server((options) {
      bodies.add(options.data);
      if (options.method == 'PUT') return _json(200, {'avatarUrl': 'https://images.test/new.jpg'});
      if (options.method == 'DELETE') return ResponseBody.fromString('', 204);
      return _json(200, _profile());
    });
    final members = repository(server);

    final url = await members.uploadAvatar('data:image/jpeg;base64,${base64Encode([1, 2, 3])}');
    await members.deleteAvatar();

    expect(url, 'https://images.test/new.jpg');
    expect(server.calls, ['GET /api/v1/member/me', 'PUT /api/v1/member/avatar', 'DELETE /api/v1/member/avatar']);
    final file = (bodies[1]! as FormData).files.single;
    expect(file.key, 'file');
    expect(file.value.length, 3);
  });

  test('a refused picture surfaces the server code', () async {
    final server = _Server((o) => o.method == 'PUT'
        ? _json(409, {'code': 'AVATAR_CHANGE_LIMIT', 'status': 409})
        : _json(200, _profile()));

    await expectLater(
      repository(server).uploadAvatar('data:image/jpeg;base64,${base64Encode([1])}'),
      throwsA(isA<JovxApiException>().having((e) => e.code, 'code', 'AVATAR_CHANGE_LIMIT')),
    );
  });

  test('the token store is the member session', () async {
    final tokens = MemberSessionTokenStore(sessions);
    expect((await tokens.read())?.refreshToken, _springRefresh);

    await tokens.write(const spring.AuthTokens(accessToken: 'a2', refreshToken: 'r2'));
    expect(sessions.stored?.accessToken, 'a2');
    expect(sessions.stored?.refreshToken, 'r2');

    await tokens.clear();
    expect(sessions.stored, isNull);
    expect(await tokens.read(), isNull);
  });

  test('the member session is never sent to Supabase', () async {
    var requests = 0;
    final legacy = JovxApi(
      client: MockClient((_) async {
        requests++;
        return http.Response('{}', 401);
      }),
      sessions: sessions,
    );
    final session = sessions.stored!;

    Future<String> code(Future<Object?> Function() call) async {
      try {
        await call();
      } on JovxApiException catch (e) {
        return e.code;
      }
      fail('expected a failure');
    }

    expect(await code(() => legacy.function('member-points', session: session)), 'FEATURE_NOT_MIGRATED');
    expect(await code(() => legacy.rpc('any_rpc', session: session)), 'FEATURE_NOT_MIGRATED');
    expect(await code(() => legacy.refresh(session)), 'FEATURE_NOT_MIGRATED');
    expect(requests, 0);
    expect(sessions.stored, isNotNull, reason: 'a legacy call must not sign the member out');
  });
}
