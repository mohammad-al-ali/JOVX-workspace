import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/partners_list.dart';

/// [PartnersListRepository] on `GET /admin/partners`.
final class ApiPartnersListRepository implements PartnersListRepository {
  ApiPartnersListRepository(this.api);

  final JovxApi api;

  /// The server's largest page.
  static const maxLimit = 100;

  @override
  Future<PartnersPage> page({
    String query = '',
    PartnerStatus? status,
    int offset = 0,
    int limit = 25,
  }) async {
    final size = limit.clamp(1, maxLimit - 1);
    try {
      // One extra row tells whether another page follows.
      final rows = await api.partnerManagementController.list1(
        q: query.trim().isEmpty ? null : query.trim(),
        status: status == null || status == PartnerStatus.unknown ? null : status.wire,
        offset: offset,
        limit: size + 1,
      );
      return PartnersPage([
        for (final row in rows.take(size)) ?_partner(row),
      ], hasMore: rows.length > size);
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw PartnersListException(switch (failure) {
        _ when failure.isNetwork => PartnersListFailure.network,
        _ when failure.isUnauthenticated => PartnersListFailure.sessionEnded,
        _ when failure.isForbidden => PartnersListFailure.forbidden,
        _ => PartnersListFailure.unknown,
      });
    }
  }

  static ListedPartner? _partner(PartnerSummary row) {
    final id = row.partnerId ?? '';
    if (id.isEmpty) return null;
    final stores = row.storeNames ?? const <String>[];
    final firstStore = stores.isEmpty ? '' : stores.first.trim();
    final owner = (row.ownerName ?? '').trim();
    return ListedPartner(
      id: id,
      name: firstStore.isNotEmpty ? firstStore : (owner.isNotEmpty ? owner : id),
      ownerName: owner,
      phone: (row.phone ?? '').trim(),
      status: PartnerStatus.parse(row.status),
      discountPercent: row.minimumDiscountPercent,
      storeCount: row.storeCount ?? stores.length,
      tier: row.tier ?? '',
      contactPhone: (row.partnerContactPhone ?? '').trim().isEmpty ? null : row.partnerContactPhone!.trim(),
    );
  }
}
