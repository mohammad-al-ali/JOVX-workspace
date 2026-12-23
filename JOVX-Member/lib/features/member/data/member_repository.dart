import 'dart:convert';

import 'package:dio/dio.dart' show DioException, DioMediaType, FormData, MultipartFile;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/config/api_config.dart';
import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/storage/member_session_identity.dart';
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

  /// What the member really paid for the card, as the latest payment records
  /// it. Null or zero when nothing is recorded.
  final int? paidAmount;

  /// A family account's holder name (from the family profile the app already
  /// reads); empty for a holder and when the server sent none.
  final String holderName;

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
    this.paidAmount,
    this.holderName = '',
  }) : _serverDaysRemaining = daysRemaining;

  /// The price savings are measured against; null when there is none to use.
  int? get cardPrice => (paidAmount ?? 0) > 0 ? paidAmount : null;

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
      paidAmount: (m['paid_amount'] as num?)?.toInt(),
      recentTransactions: (data['recent_transactions'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
    );
  }
}

/// The Spring profile as the snapshot the member screens already render.
///
/// Savings, points and recent transactions are not part of `/api/v1/member/me`;
/// they stay empty until their features migrate.
MemberSnapshot memberSnapshotFromProfile(spring.MemberProfile profile) {
  return MemberSnapshot(
    name: profile.name ?? '',
    phone: profile.phone ?? '',
    memberNumber: profile.memberNumber ?? '',
    status: memberStatusFromProfile(profile),
    planNameAr: profile.planName ?? '',
    expiresAt: profile.expiresAt?.toLocal(),
    familySlots: profile.familySlots ?? 0,
    daysRemaining: profile.daysRemaining ?? 0,
    savings: 0,
    points: 0,
    avatarUrl: memberImageUrl(profile.avatarUrl),
    membershipKind: 'primary',
    primaryMembershipId: '',
    recentTransactions: const [],
    paidAmount: profile.paidAmount,
  );
}

/// A family account's own page (`/api/v1/member/family-profile`) as the snapshot
/// the member screens render. It shows the holder's membership: the holder's
/// member number, plan and term. A family account has no picture, no card of its
/// own and no family seats.
MemberSnapshot memberSnapshotFromFamilyProfile(spring.FamilyProfile profile) {
  final expired = profile.state?.toJson() == 'EXPIRED';
  return MemberSnapshot(
    name: profile.name ?? '',
    phone: profile.phone ?? '',
    memberNumber: profile.holderMemberNumber ?? '',
    // The holder's term is running but the card cannot be used: it is suspended.
    status: expired ? 'expired' : profile.canShowQr == false ? 'suspended' : 'active',
    planNameAr: profile.planName ?? '',
    expiresAt: profile.expiresAt?.toLocal(),
    familySlots: 0,
    daysRemaining: profile.daysRemaining ?? 0,
    savings: 0,
    // The points this account's own purchases produced; never the holder's balance.
    points: profile.pointsEarned ?? 0,
    avatarUrl: '',
    membershipKind: 'family',
    primaryMembershipId: '',
    recentTransactions: const [],
    holderName: profile.holderName ?? '',
  );
}

/// The picture address as the image widgets need it. Object storage answers
/// with a full address; local development storage answers with a path on the API.
String memberImageUrl(String? url, {String? baseUrl}) {
  final value = url?.trim() ?? '';
  if (value.isEmpty || !value.startsWith('/')) return value;
  return '${baseUrl ?? ApiConfig.baseUrl}$value';
}

/// Every picture of a product as the image widgets need them, in the
/// server's order; blank entries are left out.
List<String> memberImageUrls(List<String>? urls, {String? baseUrl}) => [
  for (final url in urls ?? const <String>[])
    if (url.trim().isNotEmpty) memberImageUrl(url, baseUrl: baseUrl),
];

/// The server's term state and card status as the status text the screens know.
String memberStatusFromProfile(spring.MemberProfile profile) {
  if (profile.card?.status?.toJson() == 'SUSPENDED') return 'suspended';
  return profile.state?.toJson() == 'EXPIRED' ? 'expired' : 'active';
}

class MemberRepository {
  final SessionStore sessions;
  final spring.JovxApi? _memberApi;
  MemberRepository({SessionStore? sessions, spring.JovxApi? memberApi})
      : sessions = sessions ?? SessionStore(),
        _memberApi = memberApi;

  /// The signed-in member's profile from the Spring API.
  Future<spring.MemberProfile> profile() => _call((client) => client.memberController.me());

  Future<T> _call<T>(Future<T> Function(spring.JovxApi client) request) async {
    if (await sessions.readMember() == null) throw JovxApiException('AUTH_REQUIRED');
    final spring.JovxApi client = _memberApi ?? appContainer.read(jovxApiProvider);
    try {
      return await request(client);
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }

  /// The signed-in account as the member screens render it: the card holder's
  /// profile, or a family account's own page (`/member/me` is the holder's only).
  Future<MemberSnapshot> me() async {
    if (isFamilyMemberSession(await sessions.readMember())) {
      return memberSnapshotFromFamilyProfile(
        await _call((client) => client.familyAccountController.familyProfile()),
      );
    }
    return memberSnapshotFromProfile(await profile());
  }

  /// Uploads the JPEG the image picker produced and returns its address.
  Future<String> uploadAvatar(String jpegDataUri) async {
    final List<int> bytes;
    try {
      bytes = base64Decode(jpegDataUri.substring(jpegDataUri.indexOf(',') + 1));
    } on FormatException {
      throw JovxApiException('IMAGE_UNREADABLE');
    }
    // A multipart body cannot be sent twice, so an expired access token is
    // renewed by this call instead of in the middle of the upload.
    await profile();
    final view = await _call(
      (client) => client.memberController.uploadAvatar(
        body: FormData.fromMap({
          'file': MultipartFile.fromBytes(
            bytes,
            filename: 'avatar.jpg',
            contentType: DioMediaType('image', 'jpeg'),
          ),
        }),
      ),
    );
    return memberImageUrl(view.avatarUrl);
  }

  Future<void> deleteAvatar() => _call((client) => client.memberController.deleteAvatar());
}
