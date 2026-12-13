import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/localization/jovx_partner_auth_strings.dart';
import '../../../core/network/api_providers.dart';
import '../domain/partner_models.dart';
import '../domain/partner_workspace_repository.dart';

/// [PartnerWorkspaceRepository] on the Spring API: `GET /partner/workspace`
/// (partner id, owner or employee), `GET /partner/sales/context` (partner and store
/// names) and `GET /partner/sales` (latest sales). Replaces the legacy `partner-me`.
final class ApiPartnerWorkspaceRepository implements PartnerWorkspaceRepository {
  ApiPartnerWorkspaceRepository({spring.JovxApi? api}) : _injectedApi = api;

  final spring.JovxApi? _injectedApi;

  spring.JovxApi get _api => _injectedApi ?? appContainer.read(partnerJovxApiProvider);

  @override
  Future<PartnerMe> load({int transactionLimit = 12}) async {
    try {
      final results = await Future.wait<Object>([
        _api.partnerController.workspace(),
        _api.salesController.context(),
        _recentSales(transactionLimit),
      ]);
      return partnerMeFrom(
        workspace: results[0] as spring.WorkspaceResponse,
        context: results[1] as spring.SalesContext,
        sales: results[2] as List<spring.SaleView>,
      );
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  /// An employee without the right to read sales gets 403: the dashboard then
  /// shows no recent sales, it does not fail.
  Future<List<spring.SaleView>> _recentSales(int limit) async {
    try {
      return await _api.salesController.history(offset: 0, limit: limit.clamp(1, 100));
    } on Object catch (error) {
      if (legacyApiException(error).status == 403) return const <spring.SaleView>[];
      rethrow;
    }
  }
}

/// Builds the dashboard's view of the signed-in partner account from the Spring answers.
PartnerMe partnerMeFrom({
  required spring.WorkspaceResponse workspace,
  required spring.SalesContext context,
  required List<spring.SaleView> sales,
}) {
  final stores = (context.stores ?? const <spring.StoreOption>[]).where((s) => s.active != false).toList();
  final branch = stores.isEmpty ? '' : (stores.first.name ?? '');
  return PartnerMe(
    assignment: PartnerAssignment(
      staffId: '',
      // The dashboard knows 'owner', 'manager' and anything else (a cashier).
      role: (workspace.owner ?? context.owner ?? false) ? 'owner' : 'staff',
      partnerId: workspace.partnerId ?? '',
      partnerName: (context.partnerName ?? '').trim().isEmpty ? JovxPartnerAuthStrings.defaultPartnerName : context.partnerName!.trim(),
      defaultDiscountBps: (((workspace.minimumDiscountPercent ?? 0) * 100)).round(),
      branchId: stores.isEmpty ? '' : (stores.first.id ?? ''),
      branchName: branch.isEmpty ? JovxPartnerAuthStrings.defaultBranchName : branch,
    ),
    recentTransactions: [for (final sale in sales) _transactionFrom(sale)],
  );
}

PartnerTransaction _transactionFrom(spring.SaleView sale) {
  final cancelled = sale.status is spring.SaleViewStatusKnown &&
      (sale.status as spring.SaleViewStatusKnown).value == spring.SaleViewStatusValue.cancelled;
  return PartnerTransaction(
    id: sale.id ?? '',
    memberName: (sale.member?.name ?? '').trim().isEmpty ? JovxPartnerAuthStrings.defaultMemberName : sale.member!.name!.trim(),
    memberNumber: sale.member?.memberNumber ?? '',
    branchName: sale.storeName ?? '',
    status: cancelled ? 'reversed' : 'confirmed',
    grossSyp: sale.grossAmount ?? 0,
    discountSyp: sale.discountAmount ?? 0,
    netSyp: sale.netAmount ?? 0,
    discountBps: ((sale.discountPercent ?? 0) * 100).round(),
    confirmedAt: sale.createdAt,
  );
}
