import 'dart:async';

import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/storage/session_store.dart';
import '../domain/savings_models.dart';
import '../../../core/localization/jovx_l10n.dart';

/// The member's savings from the Spring API: the personal and household totals
/// (`GET /member/savings`) and the card's purchases (`GET /member/purchases`).
class SavingsRepository {
  /// Purchases fetched for the history list and the per-partner breakdown.
  static const _pageSize = 100;

  final SessionStore sessions;
  final spring.JovxApi? _api;

  SavingsRepository({SessionStore? sessions, spring.JovxApi? api})
    : sessions = sessions ?? SessionStore(),
      _api = api;

  Future<SavingsSnapshot> load() async {
    if (await sessions.readMember() == null) {
      throw JovxApiException('AUTH_REQUIRED');
    }
    final spring.JovxApi client = _api ?? appContainer.read(jovxApiProvider);
    try {
      // Only the totals come from the first call. Its list leaves cancelled
      // sales out, so the history keeps coming from the purchases.
      final (totals, purchases) = await (
        client.salesController.savings(limit: 1),
        client.salesController.purchases(limit: _pageSize),
      ).wait;
      return savingsSnapshotFromApi(totals, purchases, now: DateTime.now());
    } on ParallelWaitError<Object?, (AsyncError?, AsyncError?)> catch (error) {
      final cause = (error.errors.$1 ?? error.errors.$2)!;
      throw legacyApiException(cause.error);
    }
  }
}

/// Shapes the API answers into the snapshot the savings screens already render.
///
/// The household total covers every purchase of the card. The personal one is
/// the member's own: the holder's sales not started by a family account.
SavingsSnapshot savingsSnapshotFromApi(
  spring.MemberSavings totals,
  spring.MemberPurchases purchases, {
  required DateTime now,
}) {
  final sales = purchases.items ?? const <spring.SaleView>[];
  final completed = sales
      .where((sale) => sale.status != spring.SaleViewStatus.cancelled)
      .toList(growable: false);
  final thisMonth = completed.where((sale) {
    final at = sale.createdAt?.toLocal();
    return at != null && at.year == now.year && at.month == now.month;
  });
  int sum(
    Iterable<spring.SaleView> rows,
    int? Function(spring.SaleView) pick,
  ) => rows.fold(0, (total, sale) => total + (pick(sale) ?? 0));

  final familySavings = totals.familySavings ?? purchases.totalSavings ?? 0;
  return SavingsSnapshot.fromJson({
    'total_savings': familySavings,
    'personal_savings': totals.personalSavings ?? 0,
    'family_total_savings': familySavings,
    'household_size': totals.householdSize ?? 1,
    'is_family': totals.holder == false,
    'summary': {
      'confirmed_count': purchases.purchases ?? completed.length,
      'reversed_count': sales.length - completed.length,
      'partner_confirmed_count': purchases.purchases ?? completed.length,
      'gross_total_syp': sum(completed, (sale) => sale.grossAmount),
      'net_total_syp': sum(completed, (sale) => sale.netAmount),
      'partner_savings_syp': familySavings,
      'month_savings_syp': sum(thisMonth, (sale) => sale.discountAmount),
      'month_transactions': thisMonth.length,
    },
    'rows': [for (final sale in sales) savingsRowJson(sale)],
  });
}

/// One purchase as a history row of the savings screens.
Map<String, Object?> savingsRowJson(spring.SaleView sale) => {
  'id': sale.id ?? '',
  'source': 'partner',
  'partner_name': sale.partnerName ?? sale.storeName ?? '',
  'branch_name': sale.storeName ?? '',
  'gross_syp': sale.grossAmount ?? 0,
  'discount_syp': sale.discountAmount ?? 0,
  'net_syp': sale.netAmount ?? 0,
  'paid_total_syp': sale.netAmount ?? 0,
  'status': sale.status == spring.SaleViewStatus.cancelled
      ? 'reversed'
      : 'confirmed',
  'confirmed_at': sale.createdAt?.toIso8601String(),
  'reversed_at': sale.cancelledAt?.toIso8601String(),
};

String savingsErrorText(JovxApiException error) {
  switch (error.code) {
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
    case 'SESSION_REFRESH_FAILED':
      return jovxL10n.sessionSignInExpired;
    case 'MEMBERSHIP_NOT_FOUND':
      return jovxL10n.savingsNoMembership;
    case 'NETWORK_TIMEOUT':
      return jovxL10n.errorSlowRefresh;
    case 'NETWORK_ERROR':
      return jovxL10n.errorServerUnreachable;
    case 'SAVINGS_LOAD_FAILED':
      return jovxL10n.savingsLogLoadFailed;
    default:
      return jovxL10n.savingsLoadAllFailed;
  }
}
