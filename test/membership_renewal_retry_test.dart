import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/membership/renewal_repository.dart';

class TestSessions extends Fake implements SessionStore {
  @override
  Future<StoredSession?> readMember() async => const StoredSession(accessToken: 'fixture', refreshToken: 'fixture');
}
class TestApi extends Fake implements JovxApi {
  bool fail = true;
  final List<String> keys = [];
  @override
  Future<Map<String, dynamic>> function(String slug, {String method = 'POST', Map<String, dynamic>? body,
    StoredSession? session, JovxSessionRole sessionRole = JovxSessionRole.member,
    Map<String, String>? query, bool retry401 = true}) async {
    keys.add(body!['client_key'] as String);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('jovx_renewal_request_${body['membership_id']}'), keys.last);
    if (fail) throw JovxApiException('NETWORK_TIMEOUT');
    return {'ok': true, 'request': {'status': 'pending'}};
  }
}
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('timeout retains a durable key; a new repository retries that exact request', () async {
    SharedPreferences.setMockInitialValues({});
    final api = TestApi();
    final quote = {'membership_id': 'member-one', 'expires_at': '2026-11-15T10:00:00Z', 'price_syp': 190000};
    await expectLater(RenewalRepository(api: api, sessions: TestSessions()).request(quote), throwsA(isA<JovxApiException>()));
    api.fail = false;
    await RenewalRepository(api: api, sessions: TestSessions()).request(quote);
    expect(api.keys[0], api.keys[1]);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('jovx_renewal_request_member-one'), isFalse);
  });
  test('pending retry keys are isolated by membership', () async {
    SharedPreferences.setMockInitialValues({});
    final api = TestApi();
    for (final id in ['one', 'two']) {
      await expectLater(RenewalRepository(api: api, sessions: TestSessions()).request({'membership_id': id}), throwsA(isA<JovxApiException>()));
    }
    expect(api.keys[0], isNot(api.keys[1]));
  });
}
