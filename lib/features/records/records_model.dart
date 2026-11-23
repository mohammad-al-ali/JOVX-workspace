import '../../core/utils/admin_utils.dart';
import '../../core/utils/admin_week.dart';
import '../../widgets/admin_catalog_browser.dart';
import '../more/oversight_v2_model.dart';

enum RecordKind { transactions, audit, deletions }

List<String> recordDateFields(RecordKind kind) => switch (kind) {
  RecordKind.transactions => const ['confirmed_at', 'created_at'],
  RecordKind.audit => const ['created_at'],
  RecordKind.deletions => const ['requested_at', 'created_at'],
};

String recordWeekId(Map<String, dynamic> row, RecordKind kind) {
  final date = AdminWeek.recordTime(row, recordDateFields(kind));
  return date == null ? 'undated' : AdminWeek.date(AdminWeek.start(date));
}

List<Map<String, dynamic>> selectRecords(
  List<Map<String, dynamic>> rows, {
  required RecordKind kind,
  String query = '',
  String week = 'all',
  String filter = 'all',
}) {
  final needle = catalogSearchText(query);
  return rows
      .where((row) {
        if (week != 'all' && recordWeekId(row, kind) != week) return false;
        if (kind == RecordKind.transactions && filter != 'all') {
          final target = filter == 'confirmed'
              ? TransactionRecordFilter.confirmed
              : TransactionRecordFilter.reversed;
          if (filterTransactionRecords([row], filter: target).isEmpty) {
            return false;
          }
        }
        if (kind == RecordKind.audit &&
            filter != 'all' &&
            auditRecordCategory(row).name != filter) {
          return false;
        }
        if (kind == RecordKind.deletions &&
            filter != 'all' &&
            s(row['status']) != filter) {
          return false;
        }
        if (needle.isEmpty) return true;
        final fields = switch (kind) {
          RecordKind.transactions => [
            'member_name',
            'member_number',
            'partner_name',
            'branch_name',
            'status',
            'id',
          ],
          RecordKind.audit => [
            'action',
            'entity_type',
            'entity_id',
            'actor_user_id',
            'id',
          ],
          RecordKind.deletions => [
            'member_name',
            'member_number',
            'phone',
            'request_ref',
            'id',
          ],
        };
        return [
          ...fields.map((f) => s(row[f])),
          if (kind == RecordKind.audit) auditActionArabic(row['action']),
          if (kind == RecordKind.audit) auditEntityArabic(row['entity_type']),
        ].any((value) => catalogSearchText(value).contains(needle));
      })
      .toList(growable: false);
}

({int count, int gross, int savings, int net}) transactionTotals(
  List<Map<String, dynamic>> rows,
) {
  final confirmed = filterTransactionRecords(
    rows,
    filter: TransactionRecordFilter.confirmed,
  );
  return (
    count: confirmed.length,
    gross: confirmed.fold(0, (sum, row) => sum + i(row['gross_syp'])),
    savings: confirmed.fold(0, (sum, row) => sum + i(row['discount_syp'])),
    net: confirmed.fold(0, (sum, row) => sum + i(row['net_syp'])),
  );
}

String recordTimeLabel(Map<String, dynamic> row, RecordKind kind) {
  final date = AdminWeek.recordTime(row, recordDateFields(kind));
  if (date == null) return 'التاريخ غير متوفر';
  return '${AdminWeek.date(date)}  ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}
