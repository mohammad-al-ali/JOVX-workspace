import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../../../core/storage/session_store.dart';
import '../domain/family_repository.dart';

/// [FamilyRepository] on the Spring API: `/api/v1/member/family-accounts`,
/// `/api/v1/member/family-profile`, `/api/v1/member/savings` and `/api/v1/member/points`.
final class ApiFamilyRepository implements FamilyRepository {
  ApiFamilyRepository({SessionStore? sessions, spring.JovxApi? api})
      : _sessions = sessions ?? SessionStore(),
        _api = api;

  final SessionStore _sessions;
  final spring.JovxApi? _api;

  spring.JovxApi get _client => _api ?? appContainer.read(jovxApiProvider);

  @override
  Future<FamilyOverview> loadOverview() async {
    final overview = await _call(() => _client.familyAccountController.listFamilyAccounts());
    final accounts = [for (final a in overview.accounts ?? const <spring.FamilyAccountView>[]) _account(a)];
    return FamilyOverview(slots: overview.slots ?? 0, used: overview.used ?? accounts.length, accounts: accounts);
  }

  @override
  Future<FamilyProfile> loadProfile() async {
    final p = await _call(() => _client.familyAccountController.familyProfile());
    return FamilyProfile(
      name: p.name ?? '',
      holderName: p.holderName ?? '',
      holderMemberNumber: p.holderMemberNumber ?? '',
      planName: p.planName ?? '',
      expiresAt: p.expiresAt?.toLocal(),
      expired: p.state?.toJson() == 'EXPIRED',
      daysRemaining: p.daysRemaining ?? 0,
      canShowQr: p.canShowQr ?? false,
    );
  }

  @override
  Future<FamilyWallet> loadWallet() async {
    final savings = await _call(() => _client.salesController.savings(limit: 1));
    int? points;
    try {
      points = await _call(() async => (await _client.pointsController.balance()).balance ?? 0);
    } on JovxApiException {
      // The savings are still worth showing without the balance.
      points = null;
    }
    return FamilyWallet(
      familySavings: savings.familySavings ?? 0,
      personalSavings: savings.personalSavings ?? 0,
      points: points,
    );
  }

  @override
  Future<FamilyAccount> create({
    required String requestId,
    required String name,
    required String phone,
    required String pin,
  }) async {
    final created = await _call(
      () => _client.familyAccountController.createFamilyAccount(
        body: spring.CreateFamilyAccountRequest(requestId: requestId, name: name, phone: phone, pin: pin),
      ),
    );
    return _account(created);
  }

  @override
  Future<void> resetPin(String accountId, String pin) =>
      _call(() => _client.familyAccountController.resetFamilyAccountPin(
            accountId: accountId,
            body: spring.FamilyPinRequest(pin: pin),
          ));

  @override
  Future<void> remove(String accountId) =>
      _call(() => _client.familyAccountController.removeFamilyAccount(accountId: accountId));

  FamilyAccount _account(spring.FamilyAccountView v) =>
      FamilyAccount(id: v.id ?? '', name: v.name ?? '', phone: v.phone ?? '', createdAt: v.createdAt?.toLocal());

  Future<T> _call<T>(Future<T> Function() request) async {
    if (await _sessions.readMember() == null) throw JovxApiException('AUTH_REQUIRED');
    try {
      return await request();
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }
}
