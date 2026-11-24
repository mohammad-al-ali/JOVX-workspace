import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../../../core/utils/jovx_member_presentation.dart';

class MemberSnapshot {
  final String name;
  final String phone;
  final String memberNumber;
  final String status;
  final String planNameAr;
  final DateTime? expiresAt;
  final int familySlots;
  final int _serverDaysRemaining;
  final int savings;
  final int points;
  final String avatarUrl;
  final String membershipKind;
  final String primaryMembershipId;
  final List<Map<String, dynamic>> recentTransactions;

  const MemberSnapshot({
    required this.name,
    required this.phone,
    required this.memberNumber,
    required this.status,
    required this.planNameAr,
    required this.expiresAt,
    required this.familySlots,
    required int daysRemaining,
    required this.savings,
    required this.points,
    required this.avatarUrl,
    required this.membershipKind,
    required this.primaryMembershipId,
    required this.recentTransactions,
  }) : _serverDaysRemaining = daysRemaining;

  bool get isFamily => membershipKind == 'family';
  bool get isPrimary => !isFamily;

  int get daysRemaining => JovxMemberPresentation.daysRemaining(
        expiresAt: expiresAt,
        fallback: _serverDaysRemaining,
      );

  String get displayMemberNumber =>
      JovxMemberPresentation.memberNumber(memberNumber);

  JovxMembershipState get membershipState => JovxMemberPresentation.state(
        status: status,
        expiresAt: expiresAt,
        fallbackDays: _serverDaysRemaining,
      );

  factory MemberSnapshot.fromJson(Map<String, dynamic> data) {
    final p = Map<String, dynamic>.from(data['profile'] as Map? ?? const {});
    final m = Map<String, dynamic>.from(data['membership'] as Map? ?? const {});
    final user = Map<String, dynamic>.from(data['user'] as Map? ?? const {});
    return MemberSnapshot(
      name: (p['full_name'] ?? '').toString(),
      phone: (user['phone'] ?? p['phone'] ?? '').toString(),
      memberNumber: (m['member_number'] ?? '').toString(),
      status: (m['status'] ?? '').toString(),
      planNameAr: (m['plan_name_ar'] ?? '').toString(),
      expiresAt: DateTime.tryParse(
        (m['expires_at'] ?? '').toString(),
      )?.toLocal(),
      familySlots: (m['family_slots'] as num?)?.toInt() ?? 0,
      daysRemaining: (m['days_remaining'] as num?)?.toInt() ?? 0,
      savings: (m['savings_syp'] as num?)?.toInt() ?? 0,
      points: (m['points_balance'] as num?)?.toInt() ?? 0,
      avatarUrl: (p['avatar_url'] ?? '').toString(),
      membershipKind: (m['membership_kind'] ?? 'primary').toString(),
      primaryMembershipId: (m['primary_membership_id'] ?? '').toString(),
      recentTransactions: (data['recent_transactions'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
    );
  }
}

class MemberRepository {
  final JovxApi api;
  final SessionStore sessions;
  MemberRepository({JovxApi? api, SessionStore? sessions})
      : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore();

  Future<MemberSnapshot> me() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    final data = await api.function(
      JovxEndpoints.memberMe,
      method: 'GET',
      session: session,
      query: const {'mode': 'summary'},
    );
    return MemberSnapshot.fromJson(data);
  }

  Future<String> uploadAvatar(String jpegDataUri) async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    final data = await api.function(
      JovxEndpoints.memberAvatar,
      session: session,
      body: {
        'action': 'upload',
        'image_base64': jpegDataUri,
      },
    );
    return (data['avatar_url'] ?? '').toString();
  }

  Future<void> deleteAvatar() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    await api.function(
      JovxEndpoints.memberAvatar,
      session: session,
      body: const {'action': 'delete'},
    );
  }
}
