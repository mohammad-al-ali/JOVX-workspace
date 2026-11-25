import '../../../core/config/jovx_config.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import 'package:jovx_api_client/jovx_api_client.dart' show MemberProfile;

import '../../../core/storage/session_store.dart';
import '../../../core/utils/jovx_member_presentation.dart';
import '../../member/data/member_repository.dart';
import '../domain/account_models.dart';

/// The Spring profile as the account screen's details. Fields the API does not
/// serve yet (phone, birth date, avatar, plan code, savings, points) stay empty.
AccountDetails accountDetailsFromProfile(MemberProfile profile) {
  final expiresAt = profile.expiresAt?.toLocal();
  return AccountDetails(
    name: profile.name ?? '',
    phone: '',
    avatarUrl: '',
    accountStatus: '',
    profileCreatedAt: null,
    memberNumber: profile.memberNumber ?? '',
    planCode: '',
    planName: profile.planName ?? '',
    membershipStatus: memberStatusFromProfile(profile),
    activatedAt: null,
    startsAt: profile.startsAt?.toLocal(),
    expiresAt: expiresAt,
    daysRemaining: JovxMemberPresentation.daysRemaining(expiresAt: expiresAt),
    familySlots: 0,
    savingsSyp: 0,
    pointsBalance: 0,
    cardPublicId: profile.card?.maskedCode ?? '',
    cardStatus: (profile.card?.status?.toJson() ?? '').toLowerCase(),
    cardExpiresAt: null,
  );
}

class AccountRepository {
  final JovxApi api;
  final SessionStore sessions;

  final MemberRepository members;

  AccountRepository({
    JovxApi? api,
    SessionStore? sessions,
    MemberRepository? members,
  })  : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore(),
        members = members ?? MemberRepository(sessions: sessions);

  Future<AccountDetails> loadDetails() async =>
      accountDetailsFromProfile(await members.profile());

  Future<AccountDeletionRequest?> deletionStatus() async {
    final session = await _memberSession();
    final data = await api.function(
      JovxEndpoints.memberAccountDeletion,
      method: 'GET',
      session: session,
    );
    final raw = data['request'];
    if (raw is! Map) return null;
    return AccountDeletionRequest.fromJson(
      Map<String, dynamic>.from(raw),
    );
  }

  Future<AccountDeletionRequest> requestDeletion() async {
    final session = await _memberSession();
    final data = await api.function(
      JovxEndpoints.memberAccountDeletion,
      session: session,
      body: const {
        'action': 'request',
        'source': 'app',
      },
    );
    final raw = data['request'];
    if (raw is! Map) {
      throw JovxApiException('DELETION_REQUEST_INVALID');
    }
    return AccountDeletionRequest.fromJson(
      Map<String, dynamic>.from(raw),
    );
  }

  Future<void> cancelDeletion() async {
    final session = await _memberSession();
    await api.function(
      JovxEndpoints.memberAccountDeletion,
      session: session,
      body: const {'action': 'cancel'},
    );
  }

  Uri legalUri(String page) {
    return Uri.parse(
      '${JovxConfig.supabaseUrl}/functions/v1/${JovxEndpoints.legal}',
    ).replace(queryParameters: {'page': page});
  }

  Future<StoredSession> _memberSession() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    return session;
  }
}

String accountErrorText(JovxApiException error) {
  switch (error.code) {
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
    case 'SESSION_REFRESH_FAILED':
      return 'انتهت جلسة الدخول. سجّل الدخول من جديد.';
    case 'NETWORK_TIMEOUT':
      return 'الاتصال بطيء. حاول مرة أخرى.';
    case 'NETWORK_ERROR':
      return 'تعذر الاتصال بالسيرفر. تحقق من الإنترنت.';
    case 'DELETION_STATUS_FAILED':
      return 'تعذر تحميل حالة طلب حذف الحساب.';
    case 'DELETION_REQUEST_CREATE_FAILED':
      return 'تعذر إنشاء طلب الحذف. حاول مجدداً.';
    case 'DELETION_REQUEST_NOT_FOUND':
      return 'لا يوجد طلب حذف مفتوح.';
    case 'DELETION_REQUEST_NOT_CANCELLABLE':
      return 'بدأت معالجة الطلب ولم يعد قابلاً للإلغاء من التطبيق.';
    case 'DELETION_CANCEL_FAILED':
      return 'تعذر إلغاء طلب الحذف.';
    default:
      return 'تعذر إكمال العملية حالياً.';
  }
}
