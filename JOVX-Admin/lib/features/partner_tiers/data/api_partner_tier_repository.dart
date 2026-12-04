import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/partner_tiers.dart';

/// [PartnerTierRepository] on `GET /admin/partners` and
/// `PUT /admin/partners/{id}/tier`.
final class ApiPartnerTierRepository implements PartnerTierRepository {
  ApiPartnerTierRepository(this.api);

  final JovxApi api;

  /// The server's largest page.
  static const pageSize = 100;

  /// A guard against a server that never returns a short page.
  static const maxPages = 50;

  @override
  Future<List<TierPartner>> partners() async {
    final result = <TierPartner>[];
    try {
      for (var page = 0; page < maxPages; page++) {
        final rows = await api.partnerManagementController.list1(
          offset: page * pageSize,
          limit: pageSize,
        );
        for (final row in rows) {
          final partner = _partner(row);
          if (partner != null) result.add(partner);
        }
        if (rows.length < pageSize) break;
      }
    } on DioException catch (error) {
      throw ApiFailure.from(error);
    }
    return result;
  }

  @override
  Future<void> setTier(
    String partnerId,
    PartnerTierLevel tier, {
    DateTime? expiresOn,
  }) async {
    try {
      await api.partnerManagementController.setPartnerTier(
        partnerId: partnerId,
        body: TierRequest(
          tier: tier.wire,
          expiresOn: tier.featured && expiresOn != null ? _date(expiresOn) : null,
        ),
      );
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw TierChangeException(switch (failure.code) {
        'INVALID_TIER_EXPIRY' || 'INVALID_TIER' => TierChangeFailure.invalidExpiry,
        'PARTNER_NOT_FOUND' => TierChangeFailure.partnerNotFound,
        'PARTNER_TERMINATED' => TierChangeFailure.partnerTerminated,
        _ when failure.isNetwork => TierChangeFailure.network,
        _ when failure.isForbidden => TierChangeFailure.forbidden,
        _ => TierChangeFailure.unknown,
      });
    }
  }

  static TierPartner? _partner(PartnerSummary row) {
    final id = row.partnerId ?? '';
    if (id.isEmpty) return null;
    final stores = row.storeNames ?? const <String>[];
    final firstStore = stores.isEmpty ? '' : stores.first.trim();
    final owner = (row.ownerName ?? '').trim();
    return TierPartner(
      id: id,
      name: firstStore.isNotEmpty ? firstStore : (owner.isNotEmpty ? owner : id),
      storeCount: row.storeCount ?? stores.length,
      tier: PartnerTierLevel.parse(row.tier),
      expiresOn: DateTime.tryParse(row.tierExpiresOn ?? ''),
      terminated: row.status == 'TERMINATED',
    );
  }

  static String _date(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}
