import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../../daily_rewards/domain/daily_reward_models.dart';
import '../../member/data/member_repository.dart';

class HomeBootstrapSnapshot {
  final MemberSnapshot member;
  final DailyRewardStatus dailyReward;

  const HomeBootstrapSnapshot({
    required this.member,
    required this.dailyReward,
  });
}

class HomeBootstrapRepository {
  final JovxApi api;
  final SessionStore sessions;

  HomeBootstrapRepository({JovxApi? api, SessionStore? sessions})
    : api = api ?? JovxApi(),
      sessions = sessions ?? SessionStore();

  Future<HomeBootstrapSnapshot> load() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    final data = await api.function(
      JovxEndpoints.memberHomeBootstrap,
      method: 'GET',
      session: session,
      query: const {'lite': '1'},
    );
    return HomeBootstrapSnapshot(
      member: MemberSnapshot.fromJson(
        Map<String, dynamic>.from(data['member'] as Map? ?? const {}),
      ),
      dailyReward: DailyRewardStatus.fromJson(
        Map<String, dynamic>.from(data['daily_reward'] as Map? ?? const {}),
      ),
    );
  }
}
