import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../domain/daily_reward_models.dart';

class DailyRewardsRepository {
  final JovxApi api;
  final SessionStore sessions;
  DailyRewardsRepository({JovxApi? api, SessionStore? sessions})
    : api = api ?? JovxApi(),
      sessions = sessions ?? SessionStore();

  Future<DailyRewardStatus> status() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    final data = await api.function(
      JovxEndpoints.memberDailyRewards,
      method: 'GET',
      session: session,
    );
    return DailyRewardStatus.fromJson(data);
  }

  Future<DailyRewardClaim> reserve() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    final data = await api.function(
      JovxEndpoints.memberDailyRewards,
      method: 'POST',
      session: session,
      body: const {'action': 'reserve'},
    );
    return DailyRewardClaim.fromJson(
      Map<String, dynamic>.from(data['claim'] as Map? ?? const {}),
    );
  }

  Future<DailyRewardClaim> reveal(String claimId) async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    final data = await api.function(
      JovxEndpoints.memberDailyRewards,
      method: 'POST',
      session: session,
      body: {'action': 'reveal', 'claim_id': claimId},
    );
    return DailyRewardClaim.fromJson(
      Map<String, dynamic>.from(data['claim'] as Map? ?? const {}),
    );
  }
}
