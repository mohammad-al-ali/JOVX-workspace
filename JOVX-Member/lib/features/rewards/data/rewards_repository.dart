import '../../../core/network/jovx_api.dart';
import '../../../core/storage/session_store.dart';

class RewardsRepository {
  final JovxApi api;
  final SessionStore sessions;
  RewardsRepository({JovxApi? api, SessionStore? sessions})
      : api = api ?? JovxApi(), sessions = sessions ?? SessionStore();

  Future<Map<String, dynamic>> load() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');

    try {
      return await api.function(
        'member-rewards',
        method: 'GET',
        session: session,
      );
    } on JovxApiException catch (e) {
      if (e.code == 'AUTH_REQUIRED' ||
          e.code == 'INVALID_SESSION' ||
          e.code == 'SESSION_REFRESH_FAILED') {
        rethrow;
      }

      // Safe fallback: prizes remain visible even if the Edge Function or
      // claim-token enrichment is temporarily unavailable.
      final raw = await api.rpc(
        'member_rewards_v1',
        body: const <String, dynamic>{},
        session: session,
      );
      final value = raw['data'] ?? raw['result'] ?? raw;
      final rewards = value is List
          ? value
          : (value is Map<String, dynamic> && value['rewards'] is List)
              ? value['rewards'] as List
              : const <dynamic>[];
      return <String, dynamic>{
        'ok': true,
        'eligible': true,
        'rewards': rewards,
        'active_cycles': const <dynamic>[],
        'degraded': true,
        'degraded_reason': e.code,
      };
    }
  }
}
