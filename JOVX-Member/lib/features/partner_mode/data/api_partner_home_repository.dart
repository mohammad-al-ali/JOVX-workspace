import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/localization/jovx_partner_auth_strings.dart';
import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../domain/partner_home_repository.dart';
import 'api_partner_sales_repository.dart' show itemFromSaleView;

/// [PartnerHomeRepository] on the Spring API with the partner's session:
/// `GET /partner/workspace`, `/partner/sales/context`, `/partner/wallet`,
/// `/partner/sales/summary` and `/partner/sales`.
final class ApiPartnerHomeRepository implements PartnerHomeRepository {
  ApiPartnerHomeRepository({spring.JovxApi? api}) : _injectedApi = api;

  final spring.JovxApi? _injectedApi;

  spring.JovxApi get _api => _injectedApi ?? appContainer.read(partnerJovxApiProvider);

  @override
  Future<PartnerHomeHeader> header() async {
    try {
      final context = await _api.salesController.context();
      final stores = (context.stores ?? const <spring.StoreOption>[]).where((s) => s.active != false).toList();
      final name = (context.partnerName ?? '').trim();
      return PartnerHomeHeader(
        partnerName: name.isEmpty ? JovxPartnerAuthStrings.defaultPartnerName : name,
        storeName: stores.isEmpty ? '' : (stores.first.name ?? '').trim(),
        owner: context.owner ?? false,
      );
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<PartnerWalletBalance?> wallet() async {
    try {
      final wallet = await _api.walletController.own();
      return PartnerWalletBalance(balance: wallet.balance ?? 0, lowBalanceThreshold: wallet.lowBalanceThreshold ?? 0);
    } catch (error) {
      final failure = legacyApiException(error);
      if (failure.status == 403) return null;
      throw failure;
    }
  }

  @override
  Future<PartnerSalesSummary> summary({required int days}) async {
    try {
      final s = await _api.salesController.summary(days: days);
      return PartnerSalesSummary(
        days: s.days ?? days,
        sales: s.sales ?? 0,
        customers: s.customers ?? 0,
        gross: s.grossAmount ?? 0,
        discount: s.discountAmount ?? 0,
        net: s.netAmount ?? 0,
        points: s.points ?? 0,
        daily: [
          for (final d in s.daily ?? const <spring.DailySalesView>[])
            if (DateTime.tryParse(d.date ?? '') case final day?)
              PartnerDailySales(day: day, sales: d.sales ?? 0, net: d.netAmount ?? 0),
        ],
        topProducts: [
          for (final p in s.topProducts ?? const <spring.TopProductView>[])
            PartnerTopProduct(name: (p.name ?? '').trim(), quantity: p.quantity ?? 0, net: p.net ?? 0),
        ],
      );
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<List<PartnerSaleItem>> sales({
    required int offset,
    required int limit,
    int? days,
    PartnerSaleStatus? status,
  }) async {
    try {
      final sales = await _api.salesController.history(
        offset: offset,
        limit: limit.clamp(1, 100),
        days: days,
        status: switch (status) {
          PartnerSaleStatus.completed => 'COMPLETED',
          PartnerSaleStatus.cancelled => 'CANCELLED',
          null => null,
        },
      );
      return [for (final sale in sales) itemFromSaleView(sale)];
    } catch (error) {
      throw legacyApiException(error);
    }
  }
}
