import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/member_directory.dart';

/// [MemberDirectoryRepository] on `/admin/members`.
final class ApiMemberDirectoryRepository implements MemberDirectoryRepository {
  ApiMemberDirectoryRepository(this.api);

  final JovxApi api;

  MembershipAdminControllerClient get _members => api.membershipAdminController;

  @override
  Future<List<MemberRow>> search(
    String query, {
    MemberFilter filter = MemberFilter.all,
  }) => _call(() async {
    final typed = query.trim();
    final found = await _members.members(
      q: typed.isEmpty ? null : typed,
      filter: switch (filter) {
        MemberFilter.all => null,
        MemberFilter.active => MembersFilter.active,
        MemberFilter.expired => MembersFilter.expired,
        MemberFilter.cardSuspended => MembersFilter.cardSuspended,
      },
    );
    return [
      for (final row in found)
        if ((row.id ?? '').isNotEmpty)
          MemberRow(
            id: row.id!,
            memberNumber: row.memberNumber ?? '',
            name: (row.name ?? '').trim(),
            phone: row.phone ?? '',
            planName: (row.planName ?? '').trim(),
            state: _state(row.state?.toJson()),
            claimed: row.claimed ?? false,
            expiresAt: row.expiresAt,
            cardStatus: _cardStatus(row.cardStatus?.toJson()),
          ),
    ];
  });

  @override
  Future<MemberFile> file(String memberId) => _call(() async {
    final detail = await _members.member(memberId: memberId);
    final card = detail.card;
    return MemberFile(
      id: detail.id ?? memberId,
      memberNumber: detail.memberNumber ?? '',
      name: (detail.name ?? '').trim(),
      phone: detail.phone ?? '',
      planName: (detail.planName ?? '').trim(),
      state: _state(detail.state?.toJson()),
      claimed: detail.claimed ?? false,
      startsAt: detail.startsAt,
      expiresAt: detail.expiresAt,
      card: card == null
          ? null
          : MemberCard(
              code: card.code ?? '',
              status:
                  _cardStatus(card.status?.toJson()) ??
                  MemberCardStatus.unknown,
              batchLabel: (card.batchLabel ?? '').trim(),
              assignedAt: card.assignedAt,
              suspendedAt: card.suspendedAt,
            ),
    );
  });

  @override
  Future<MemberFamily> family(String memberId) => _call(() async {
    final overview = await api.familyAdminController.listMemberFamilyAccounts(
      memberId: memberId,
    );
    return MemberFamily(
      slots: overview.slots ?? 0,
      used: overview.used ?? 0,
      accounts: [
        for (final account in overview.accounts ?? const <FamilyAccountView>[])
          FamilyAccount(
            id: account.id ?? '',
            name: (account.name ?? '').trim(),
            phone: account.phone ?? '',
            createdAt: account.createdAt,
          ),
      ],
    );
  });

  @override
  Future<void> suspendCard(String memberId) =>
      _call(() => _members.suspendCard(memberId: memberId));

  @override
  Future<void> reactivateCard(String memberId) =>
      _call(() => _members.reactivateCard(memberId: memberId));

  @override
  Future<void> replaceCard(
    String memberId, {
    required String cardCode,
    String recoveryCode = '',
  }) => _call(
    () => _members.replaceCard(
      memberId: memberId,
      body: ReplaceCardRequest(
        cardCode: cardCode,
        recoveryCode: recoveryCode.trim().isEmpty ? null : recoveryCode.trim(),
      ),
    ),
  );

  @override
  Future<void> updateIdentity(
    String memberId, {
    required String name,
    required String phone,
  }) => _call(
    () => _members.updateMemberIdentity(
      memberId: memberId,
      body: MemberIdentityRequest(name: name.trim(), phone: phone.trim()),
    ),
  );

  @override
  Future<void> delete(String memberId) =>
      _call(() => api.accountDeletionController.deleteMember(memberId: memberId));

  @override
  Future<void> resetPin(String memberId, String pin) => _call(
    () => _members.resetPin1(memberId: memberId, body: ResetPinRequest(pin: pin)),
  );

  static MembershipState _state(String? raw) => switch (raw) {
    'ACTIVE' => MembershipState.active,
    'EXPIRED' => MembershipState.expired,
    _ => MembershipState.unknown,
  };

  static MemberCardStatus? _cardStatus(String? raw) => switch (raw) {
    null => null,
    'IN_STOCK' => MemberCardStatus.inStock,
    'ASSIGNED' => MemberCardStatus.assigned,
    'SUSPENDED' => MemberCardStatus.suspended,
    _ => MemberCardStatus.unknown,
  };

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw MemberDirectoryException(switch (failure.code) {
        'MEMBER_NOT_FOUND' => MemberDirectoryFailure.memberNotFound,
        'CARD_NOT_ACTIVE' => MemberDirectoryFailure.cardNotActive,
        'PIN_TOO_WEAK' => MemberDirectoryFailure.pinTooWeak,
        'MEMBER_NOT_CLAIMED' => MemberDirectoryFailure.memberNotClaimed,
        'CARD_NOT_SUSPENDED' => MemberDirectoryFailure.cardNotSuspended,
        'CARD_NOT_AVAILABLE' => MemberDirectoryFailure.cardNotAvailable,
        'INVALID_CARD_CODE' => MemberDirectoryFailure.invalidCardCode,
        'INVALID_RECOVERY_CODE' => MemberDirectoryFailure.invalidRecoveryCode,
        'PHONE_ALREADY_REGISTERED' => MemberDirectoryFailure.phoneTaken,
        'INVALID_REQUEST' => MemberDirectoryFailure.invalidDetails,
        _ when failure.isNetwork => MemberDirectoryFailure.network,
        _ when failure.isUnauthenticated => MemberDirectoryFailure.sessionEnded,
        _ when failure.isForbidden => MemberDirectoryFailure.forbidden,
        _ => MemberDirectoryFailure.unknown,
      });
    }
  }
}
