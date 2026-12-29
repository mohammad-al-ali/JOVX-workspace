import '../../../core/config/jovx_config.dart';
import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/storage/session_store.dart';
import '../../../core/utils/jovx_member_presentation.dart';
import '../../member/data/member_repository.dart';
import '../domain/account_models.dart';
import '../../../core/localization/jovx_l10n.dart';

/// The Spring profile as the account screen's details. Plan code, savings and
/// points are not part of the profile and stay empty.
AccountDetails accountDetailsFromProfile(spring.MemberProfile profile) {
  final expiresAt = profile.expiresAt?.toLocal();
  return AccountDetails(
    name: profile.name ?? '',
    phone: profile.phone ?? '',
    birthDate: DateTime.tryParse(profile.birthDate ?? ''),
    avatarUrl: memberImageUrl(profile.avatarUrl),
    accountStatus: profile.accountStatus ?? '',
    profileCreatedAt: profile.accountCreatedAt?.toLocal(),
    memberNumber: profile.memberNumber ?? '',
    planCode: '',
    planName: profile.planName ?? '',
    membershipStatus: memberStatusFromProfile(profile),
    activatedAt: profile.claimedAt?.toLocal(),
    startsAt: profile.startsAt?.toLocal(),
    expiresAt: expiresAt,
    daysRemaining: profile.daysRemaining ?? JovxMemberPresentation.daysRemaining(expiresAt: expiresAt),
    familySlots: profile.familySlots ?? 0,
    savingsSyp: 0,
    pointsBalance: 0,
    cardPublicId: profile.card?.maskedCode ?? '',
    cardStatus: (profile.card?.status?.toJson() ?? '').toLowerCase(),
    cardExpiresAt: null,
  );
}

/// Account details and the deletion request on the Spring API.
class AccountRepository {
  final SessionStore sessions;

  final MemberRepository members;
  final spring.JovxApi? _memberApi;

  AccountRepository({
    SessionStore? sessions,
    MemberRepository? members,
    spring.JovxApi? memberApi,
  })  : sessions = sessions ?? SessionStore(),
        members = members ?? MemberRepository(sessions: sessions),
        _memberApi = memberApi;

  Future<AccountDetails> loadDetails() async =>
      accountDetailsFromProfile(await members.profile());

  /// Saves the member's birth date as a calendar day.
  Future<void> updateBirthDate(DateTime day) {
    String two(int part) => part.toString().padLeft(2, '0');
    return _call(
      (client) => client.memberController.birthDate(
        body: spring.BirthDateRequest(birthDate: '${day.year}-${two(day.month)}-${two(day.day)}'),
      ),
    );
  }

  /// The member's latest deletion request, if there is one still worth showing:
  /// a cancelled request is the same as none.
  Future<AccountDeletionRequest?> deletionStatus() async {
    final status = await _call(
      (client) => client.accountDeletionController.accountDeletionStatus(),
    );
    final request = status.request;
    if (request == null) return null;
    final mapped = _deletionRequest(request);
    return mapped.status == 'cancelled' ? null : mapped;
  }

  /// The server accepts the request only with the member's current PIN.
  Future<AccountDeletionRequest> requestDeletion({required String currentPin}) async =>
      _deletionRequest(
        await _call(
          (client) => client.accountDeletionController.requestAccountDeletion(
            body: spring.CreateDeletionRequest(currentPin: currentPin),
          ),
        ),
      );

  Future<void> cancelDeletion() => _call(
        (client) => client.accountDeletionController.cancelAccountDeletion(),
      );

  Uri legalUri(String page) {
    return Uri.parse(
      '${JovxConfig.supabaseUrl}/functions/v1/${JovxEndpoints.legal}',
    ).replace(queryParameters: {'page': page});
  }

  Future<T> _call<T>(Future<T> Function(spring.JovxApi client) request) async {
    if (await sessions.readMember() == null) throw JovxApiException('AUTH_REQUIRED');
    final spring.JovxApi client = _memberApi ?? appContainer.read(jovxApiProvider);
    try {
      return await request(client);
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }
}

AccountDeletionRequest _deletionRequest(spring.DeletionRequestView view) => AccountDeletionRequest(
      id: view.id,
      requestRef: view.requestRef,
      status: view.status.toJson().toLowerCase(),
      source: view.source.toJson().toLowerCase(),
      requestedAt: view.requestedAt.toLocal(),
      updatedAt: view.updatedAt.toLocal(),
      completedAt: view.completedAt?.toLocal(),
      errorCode: view.errorCode ?? '',
    );

String accountErrorText(JovxApiException error) {
  switch (error.code) {
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
    case 'SESSION_REFRESH_FAILED':
      return jovxL10n.sessionSignInExpired;
    case 'NETWORK_TIMEOUT':
      return jovxL10n.errorSlowConnection;
    case 'NETWORK_ERROR':
      return jovxL10n.errorServerUnreachable;
    case 'BIRTH_DATE_INVALID':
      return jovxL10n.accountBirthDateInvalid;
    case 'CURRENT_PIN_INCORRECT':
      return jovxL10n.errorCurrentPinWrong;
    case 'ACCOUNT_LOCKED':
    case 'RATE_LIMITED':
      return jovxL10n.errorTooManyAttempts;
    case 'DELETION_REQUEST_NOT_FOUND':
      return jovxL10n.accountNoDeletionRequest;
    case 'DELETION_REQUEST_NOT_CANCELLABLE':
      return jovxL10n.accountDeletionAlreadyStarted;
    default:
      return jovxL10n.accountActionFailed;
  }
}
