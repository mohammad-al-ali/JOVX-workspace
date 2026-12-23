import '../../core/utils/admin_utils.dart';

enum TransactionRecordFilter { all, confirmed, reversed }

enum AuditRecordFilter { all, members, commerce, system }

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
