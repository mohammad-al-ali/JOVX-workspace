import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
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

/// The Spring profile as the snapshot the member screens already render.
///
/// Phone, avatar, family slots, savings, points and recent transactions are not
/// part of `/api/v1/member/me`; they stay empty until their features migrate.
MemberSnapshot memberSnapshotFromProfile(spring.MemberProfile profile) {
  return MemberSnapshot(
    name: profile.name ?? '',
    phone: '',
    memberNumber: profile.memberNumber ?? '',
    status: memberStatusFromProfile(profile),
    planNameAr: profile.planName ?? '',
    expiresAt: profile.expiresAt?.toLocal(),
    familySlots: 0,
    daysRemaining: 0,
    savings: 0,
    points: 0,
    avatarUrl: '',
    membershipKind: 'primary',
    primaryMembershipId: '',
    recentTransactions: const [],
  );
}

/// The server's term state and card status as the status text the screens know.
String memberStatusFromProfile(spring.MemberProfile profile) {
  if (profile.card?.status?.toJson() == 'SUSPENDED') return 'suspended';
  return profile.state?.toJson() == 'EXPIRED' ? 'expired' : 'active';
}

class MemberRepository {
  final JovxApi api;
  final SessionStore sessions;
  final spring.JovxApi? _memberApi;
  MemberRepository({JovxApi? api, SessionStore? sessions, spring.JovxApi? memberApi})
      : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore(),
        _memberApi = memberApi;

  /// The signed-in member's profile from the Spring API.
  Future<spring.MemberProfile> profile() async {
    if (await sessions.readMember() == null) throw JovxApiException('AUTH_REQUIRED');
    final spring.JovxApi client = _memberApi ?? appContainer.read(jovxApiProvider);
    try {
      return await client.memberController.me();
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }

  Future<MemberSnapshot> me() async => memberSnapshotFromProfile(await profile());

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
