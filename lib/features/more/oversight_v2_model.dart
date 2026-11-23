import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/utils/admin_utils.dart';

enum OversightHubHealth { loading, synced, partial, stale, unavailable }

enum TransactionRecordFilter { all, confirmed, reversed }

enum AuditRecordFilter { all, members, commerce, system }

class OversightHubItem {
  final AdminRouteIntent intent;
  final bool attention;
  final int count;
  final int sortOrder;
  final String stateLabel;

  const OversightHubItem({
    required this.intent,
    required this.attention,
    required this.count,
    required this.sortOrder,
    required this.stateLabel,
  });

  AdminDestinationId get destination => intent.destination;
}

/// Read-only summary of the existing financial, audit, and privacy records.
///
/// This model never infers financial risk and never performs mutations. A
/// pending account-deletion request is the only item classified as requiring
/// attention because it is an explicit unresolved queue state from the server.
class OversightV2Model {
  final OversightHubHealth health;
  final DateTime? updatedAt;
  final List<OversightHubItem> items;
  final int recentTransactions;
  final int recentAuditEvents;
  final int pendingDeletions;
  final int processingDeletions;
  final int recentGrossSyp;
  final int recentSavingsSyp;

  const OversightV2Model({
    required this.health,
    required this.updatedAt,
    required this.items,
    required this.recentTransactions,
    required this.recentAuditEvents,
    required this.pendingDeletions,
    required this.processingDeletions,
    required this.recentGrossSyp,
    required this.recentSavingsSyp,
  });

  factory OversightV2Model.fromResponses({
    required Map<String, dynamic> transactions,
    required Map<String, dynamic> audit,
    required Map<String, dynamic> accountDeletions,
    required AdminCapabilities capabilities,
    required bool loading,
    required bool hasLoaded,
    required int failedScopes,
    required int requestedScopes,
    DateTime? updatedAt,
  }) {
    final health = switch ((hasLoaded, loading, failedScopes)) {
      (false, true, _) => OversightHubHealth.loading,
      (false, false, _) => OversightHubHealth.unavailable,
      (true, true, _) => OversightHubHealth.loading,
      (true, false, 0) => OversightHubHealth.synced,
      (true, false, _)
          when requestedScopes > 0 && failedScopes >= requestedScopes =>
        OversightHubHealth.stale,
      _ => OversightHubHealth.partial,
    };

    final transactionRows = capabilities.allows(AdminCapability.transactions)
        ? mapList(transactions['rows'])
        : const <Map<String, dynamic>>[];
    final auditRows = capabilities.allows(AdminCapability.audit)
        ? mapList(audit['rows'])
        : const <Map<String, dynamic>>[];
    final deletionRows = capabilities.allows(AdminCapability.accountDeletions)
        ? mapList(accountDeletions['rows'])
        : const <Map<String, dynamic>>[];

    final pendingDeletions = deletionRows
        .where((row) => s(row['status']).toLowerCase() == 'pending')
        .length;
    final processingDeletions = deletionRows
        .where((row) => s(row['status']).toLowerCase() == 'processing')
        .length;
    final confirmedTransactionRows = filterTransactionRecords(
      transactionRows,
      filter: TransactionRecordFilter.confirmed,
    );
    final recentGrossSyp = confirmedTransactionRows.fold<int>(
      0,
      (sum, row) => sum + i(row['gross_syp']),
    );
    final recentSavingsSyp = confirmedTransactionRows.fold<int>(
      0,
      (sum, row) => sum + i(row['discount_syp']),
    );

    final items = <OversightHubItem>[
      if (capabilities.allows(AdminCapability.accountDeletions))
        OversightHubItem(
          intent: const AdminRouteIntent(
            AdminDestinationId.accountDeletions,
            payload: {'initial_status': 'pending'},
          ),
          attention: pendingDeletions > 0,
          count: pendingDeletions,
          sortOrder: pendingDeletions > 0 ? 0 : 30,
          stateLabel: pendingDeletions > 0
              ? '$pendingDeletions طلبات بانتظار المراجعة'
              : processingDeletions > 0
                  ? '$processingDeletions طلبات قيد المعالجة'
                  : 'لا توجد طلبات معلقة',
        ),
      if (capabilities.allows(AdminCapability.transactions))
        OversightHubItem(
          intent: const AdminRouteIntent(AdminDestinationId.transactions),
          attention: false,
          count: transactionRows.length,
          sortOrder: 10,
          stateLabel: transactionRows.isEmpty
              ? 'لا توجد عمليات حديثة'
              : 'قيمة العمليات المؤكدة: ${money(recentGrossSyp)}',
        ),
      if (capabilities.allows(AdminCapability.audit))
        OversightHubItem(
          intent: const AdminRouteIntent(AdminDestinationId.audit),
          attention: false,
          count: auditRows.length,
          sortOrder: 20,
          stateLabel: auditRows.isEmpty
              ? 'لا توجد أحداث حديثة'
              : '${auditRows.length} أحداث إدارية حديثة',
        ),
    ]
      ..sort((left, right) {
        if (left.attention != right.attention) {
          return left.attention ? -1 : 1;
        }
        return left.sortOrder.compareTo(right.sortOrder);
      });

    return OversightV2Model(
      health: health,
      updatedAt: updatedAt,
      items: List<OversightHubItem>.unmodifiable(items),
      recentTransactions: transactionRows.length,
      recentAuditEvents: auditRows.length,
      pendingDeletions: pendingDeletions,
      processingDeletions: processingDeletions,
      recentGrossSyp: recentGrossSyp,
      recentSavingsSyp: recentSavingsSyp,
    );
  }

  int get attentionCount => pendingDeletions;

  OversightHubItem? get primaryItem {
    for (final item in items) {
      if (item.attention) {
        return item;
      }
    }
    return null;
  }
}

List<Map<String, dynamic>> filterTransactionRecords(
  List<Map<String, dynamic>> rows, {
  String query = '',
  TransactionRecordFilter filter = TransactionRecordFilter.all,
}) {
  final needle = query.trim().toLowerCase();
  return rows.where((row) {
    final status = s(row['status']).toLowerCase();
    final reversed = mapOf(row['reversal']).isNotEmpty ||
        const {'reversed', 'cancelled'}.contains(
          status,
        );
    if (filter == TransactionRecordFilter.confirmed &&
        (reversed || status != 'confirmed')) {
      return false;
    }
    if (filter == TransactionRecordFilter.reversed && !reversed) {
      return false;
    }
    if (needle.isEmpty) {
      return true;
    }
    return [
      row['member_name'],
      row['member_number'],
      row['partner_name'],
      row['branch_name'],
      row['status'],
      row['id'],
    ].any((value) => s(value).toLowerCase().contains(needle));
  }).toList(growable: false);
}

AuditRecordFilter auditRecordCategory(Map<String, dynamic> row) {
  final value = '${s(row['entity_type'])} ${s(row['action'])}'.toLowerCase();
  if (const {'member', 'membership', 'activation', 'card', 'profile'}
      .any((token) => value.contains(token))) {
    return AuditRecordFilter.members;
  }
  if (const {
    'partner',
    'store',
    'grocery',
    'product',
    'catalog',
    'advert',
    'campaign',
  }.any((token) => value.contains(token))) {
    return AuditRecordFilter.commerce;
  }
  return AuditRecordFilter.system;
}

List<Map<String, dynamic>> filterAuditRecords(
  List<Map<String, dynamic>> rows, {
  String query = '',
  AuditRecordFilter filter = AuditRecordFilter.all,
}) {
  final needle = query.trim().toLowerCase();
  return rows.where((row) {
    if (filter != AuditRecordFilter.all && auditRecordCategory(row) != filter) {
      return false;
    }
    if (needle.isEmpty) {
      return true;
    }
    return [
      row['action'],
      row['entity_type'],
      row['entity_id'],
      row['actor_user_id'],
    ].any((value) => s(value).toLowerCase().contains(needle));
  }).toList(growable: false);
}

String auditActionArabic(dynamic raw) {
  final action = s(raw).toLowerCase();
  const exact = <String, String>{
    'store.product.review.approved': 'الموافقة على نشر منتج',
    'store.product.review.rejected': 'رفض نشر منتج',
    'store.product.unpublished_by_admin': 'إلغاء نشر منتج',
    'membership.approved': 'الموافقة على عضوية',
    'membership.rejected': 'رفض طلب عضوية',
    'membership.suspended': 'تعليق عضوية',
    'membership.reactivated': 'إعادة تفعيل عضوية',
    'transaction.reversed': 'عكس عملية مالية',
    'delivery.manual_requeue': 'إعادة إسناد رحلة يدويًا',
    'store.suborder.status_changed': 'تغيير حالة طلب متجر',
    'store.suborder.status_changed_v2': 'تغيير حالة طلب متجر',
    'support.closed': 'إغلاق تذكرة دعم',
  };
  final translated = exact[action];
  if (translated != null) {
    return translated;
  }
  if (action.isEmpty) {
    return 'إجراء إداري';
  }
  return action.replaceAll('.', ' › ').replaceAll('_', ' ');
}

String auditEntityArabic(dynamic raw) {
  final entity = s(raw).toLowerCase();
  const exact = <String, String>{
    'store_suborder': 'طلب متجر',
    'support_ticket': 'تذكرة دعم',
    'membership_application': 'طلب عضوية',
    'membership': 'عضوية',
    'member': 'عضو',
    'card': 'بطاقة',
    'partner': 'شريك',
    'product': 'منتج',
    'store_product': 'منتج متجر',
    'transaction': 'عملية مالية',
    'delivery_trip': 'رحلة توصيل',
    'courier': 'مندوب',
    'notification_campaign': 'حملة إشعار',
    'ad_campaign': 'حملة إعلانية',
  };
  return exact[entity] ?? (entity.isEmpty ? 'سجل' : entity.replaceAll('_', ' '));
}
