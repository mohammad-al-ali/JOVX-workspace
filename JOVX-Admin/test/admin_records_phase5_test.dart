import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/features/records/records_hub_screen.dart';
import 'package:jovx_admin_flutter/features/records/record_register_screen.dart';
import 'package:jovx_admin_flutter/features/records/records_model.dart';
import 'admin_commerce_phase3_test.dart';

class RecordsWorkspaceFixture extends CommerceWorkspaceFixture {
  bool failTransactions = false, failDeletions = false;
  Completer<Map<String, dynamic>>? delayedTransactions;
  final delayedStatuses = <String, Completer<Map<String, dynamic>>>{};
  final financial = <Map<String, dynamic>>[
    {
      'id': 'TX-12',
      'member_name': 'أحمد علي',
      'member_number': '120',
      'partner_name': 'محمصة الحارة',
      'branch_name': 'الفرع الرئيسي',
      'status': 'confirmed',
      'gross_syp': 1000,
      'discount_syp': 150,
      'net_syp': 850,
      'confirmed_at': '2026-10-03T08:00:00Z',
    },
    {
      'id': 'TX-13',
      'member_name': 'عملية معكوسة',
      'partner_name': 'المتجر',
      'status': 'confirmed',
      'gross_syp': 500,
      'discount_syp': 50,
      'net_syp': 450,
      'reversal': {'reason': 'إدخال مكرر'},
      'confirmed_at': '2026-10-04T08:00:00Z',
    },
    {
      'id': 'TX-old',
      'member_name': 'عضو قديم',
      'partner_name': 'متجر',
      'status': 'confirmed',
      'gross_syp': 2000,
      'discount_syp': 200,
      'net_syp': 1800,
      'confirmed_at': '2026-09-29T08:00:00Z',
    },
    {
      'id': 'TX-date',
      'member_name': 'سجل بدون تاريخ',
      'partner_name': 'متجر',
      'status': 'pending',
      'gross_syp': 300,
    },
  ];
  @override
  Future<Map<String, dynamic>> transactions() async {
    calls.add('transactions');
    if (failTransactions) throw const AdminApiException('NETWORK_TIMEOUT');
    return delayedTransactions?.future ?? {'rows': financial};
  }

  @override
  Future<Map<String, dynamic>> audit() async {
    calls.add('audit');
    return {
      'rows': [
        {
          'id': 'audit',
          'action': 'membership.approved',
          'entity_type': 'membership',
          'entity_id': 'M-123',
          'actor_user_id': 'admin-1',
          'created_at': '2026-10-04T13:30:00Z',
        },
        {
          'id': 'audit-store',
          'action': 'store.product.review.approved',
          'entity_type': 'store_product',
          'entity_id': 'P-42',
          'actor_user_id': 'admin-1',
          'created_at': '2026-10-03T14:00:00Z',
        },
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> accountDeletions({
    String status = 'pending',
  }) async {
    calls.add('deletions:$status');
    if (failDeletions) throw const AdminApiException('NETWORK_TIMEOUT');
    return delayedStatuses[status]?.future ??
        {
          'rows': [
            if (status == 'pending' || status == 'all')
              {
                'id': 'D-old',
                'member_name': 'طلب قديم معلق',
                'member_number': '140',
                'phone': '0900000000',
                'request_ref': 'DEL-1',
                'status': 'pending',
                'requested_at': '2026-09-20T08:00:00Z',
              },
            if (status == 'completed' || status == 'all')
              {
                'id': 'D-done',
                'member_name': 'طلب مكتمل',
                'status': 'completed',
                'requested_at': '2026-10-03T09:00:00Z',
              },
          ],
        };
  }
}

Future<void> chooseRecordSection(WidgetTester tester, String label) async {
  final finder = find.widgetWithText(ChoiceChip, label);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test(
    'weekly selection uses Syria Saturday boundary and preserves undated records',
    () {
      final rows = [
        {'id': 'fri', 'created_at': '2026-10-02T20:59:59Z'},
        {'id': 'sat', 'created_at': '2026-10-02T21:00:00Z'},
        {'id': 'unknown'},
      ];
      expect(recordWeekId(rows[0], RecordKind.audit), '2026-09-26');
      expect(recordWeekId(rows[1], RecordKind.audit), '2026-10-03');
      expect(
        selectRecords(
          rows,
          kind: RecordKind.audit,
          week: 'undated',
        ).single['id'],
        'unknown',
      );
      expect(selectRecords(rows, kind: RecordKind.audit).length, 3);
    },
  );
  test(
    'financial totals apply only to confirmed visible rows and exclude reversals',
    () {
      final rows = selectRecords(
        RecordsWorkspaceFixture().financial,
        kind: RecordKind.transactions,
        week: '2026-10-03',
      );
      final totals = transactionTotals(rows);
      expect(totals.count, 1);
      expect(totals.gross, 1000);
      expect(totals.savings, 150);
      expect(totals.net, 850);
      expect(
        selectRecords(
          rows,
          kind: RecordKind.transactions,
          query: 'احمد',
        ).single['id'],
        'TX-12',
      );
      expect(
        selectRecords(
          rows,
          kind: RecordKind.transactions,
          query: '١٢',
        ).single['id'],
        'TX-12',
      );
    },
  );
  test('audit search matches the Arabic action visible on screen', () {
    expect(
      selectRecords(
        [
          {'action': 'membership.approved'},
        ],
        kind: RecordKind.audit,
        query: 'الموافقة على عضوية',
      ),
      hasLength(1),
    );
  });
  testWidgets(
    'records loads only visited sections and preserves search on sync',
    (tester) async {
      final repo = RecordsWorkspaceFixture(),
          key = GlobalKey<RecordsHubScreenState>();
      await showWorkspace(
        tester,
        RecordsHubScreen(
          key: key,
          repository: repo,
          capabilities: AdminCapabilities.forRole('admin'),
        ),
      );
      expect(repo.calls, ['transactions']);
      await tester.enterText(find.byType(TextField), 'أحمد');
      await tester.pumpAndSettle();
      await chooseRecordSection(tester, 'نشاط الإدارة');
      expect(repo.calls, ['transactions', 'audit']);
      await key.currentState!.refresh();
      await tester.pumpAndSettle();
      expect(repo.calls, ['transactions', 'audit', 'audit']);
      await chooseRecordSection(tester, 'العمليات المالية');
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'أحمد',
      );
      expect(repo.calls.length, 3);
    },
  );
  testWidgets('support does not see or fetch admin activity', (tester) async {
    final repo = RecordsWorkspaceFixture();
    await showWorkspace(
      tester,
      RecordsHubScreen(
        repository: repo,
        capabilities: AdminCapabilities.forRole('support'),
      ),
    );
    expect(find.text('نشاط الإدارة'), findsNothing);
    expect(repo.calls, ['transactions']);
    await chooseRecordSection(tester, 'طلبات حذف الحساب');
    expect(repo.calls, ['transactions', 'deletions:pending']);
    expect(find.text('طلب قديم معلق'), findsOneWidget);
  });
  testWidgets(
    'read failure offers retry and warns when retaining stale financial rows',
    (tester) async {
      final repo = RecordsWorkspaceFixture()..failTransactions = true;
      final key = GlobalKey<RecordRegisterScreenState>();
      await showWorkspace(
        tester,
        RecordRegisterScreen(
          key: key,
          repository: repo,
          kind: RecordKind.transactions,
        ),
      );
      expect(find.text('لا توجد سجلات محمّلة.'), findsNothing);
      repo.failTransactions = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(key.currentState!.rows, hasLength(4));
      repo.failTransactions = true;
      await key.currentState!.refresh();
      await tester.pumpAndSettle();
      expect(find.textContaining('قد تكون قديمة'), findsOneWidget);
      expect(key.currentState!.rows, hasLength(4));
    },
  );
  testWidgets(
    'rapid deletion filters ignore an older response and status failures do not reuse other status rows',
    (tester) async {
      final repo = RecordsWorkspaceFixture();
      final key = GlobalKey<RecordRegisterScreenState>();
      await showWorkspace(
        tester,
        RecordRegisterScreen(
          key: key,
          repository: repo,
          kind: RecordKind.deletions,
        ),
      );
      repo.delayedStatuses['processing'] = Completer<Map<String, dynamic>>();
      key.currentState!.changeFilter('processing');
      await tester.pump();
      key.currentState!.changeFilter('completed');
      await tester.pumpAndSettle();
      repo.delayedStatuses['processing']!.complete({
        'rows': [
          {'member_name': 'obsolete', 'status': 'processing'},
        ],
      });
      await tester.pumpAndSettle();
      expect(key.currentState!.rows.single['id'], 'D-done');
      repo.failDeletions = true;
      key.currentState!.changeFilter('pending');
      await tester.pumpAndSettle();
      expect(key.currentState!.rows, isEmpty);
      expect(find.text('لا توجد نتائج مطابقة للبحث والتصفية.'), findsNothing);
    },
  );
  testWidgets(
    'week filter reset restores all loaded rows without an extra read',
    (tester) async {
      final repo = RecordsWorkspaceFixture();
      final key = GlobalKey<RecordRegisterScreenState>();
      await showWorkspace(
        tester,
        RecordRegisterScreen(
          key: key,
          repository: repo,
          kind: RecordKind.transactions,
        ),
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('بلا تاريخ').last);
      await tester.pumpAndSettle();
      expect(key.currentState!.visible.single['id'], 'TX-date');
      await tester.tap(find.text('مسح البحث والتصفية'));
      await tester.pumpAndSettle();
      expect(key.currentState!.visible, hasLength(4));
      expect(repo.calls, ['transactions']);
    },
  );
  testWidgets(
    'record details expose identifiers and reversed reason without mutation controls',
    (tester) async {
      final repo = RecordsWorkspaceFixture();
      await showWorkspace(
        tester,
        RecordRegisterScreen(repository: repo, kind: RecordKind.transactions),
      );
      await tester.enterText(find.byType(TextField), 'TX-13');
      await tester.pumpAndSettle();
      final title = find.text('عملية معكوسة ← المتجر');
      await tester.scrollUntilVisible(
        title,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(find.text('تفاصيل السجل'), findsOneWidget);
      expect(find.text('TX-13'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('إدخال مكرر'),
        180,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('record-details')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('إدخال مكرر'), findsOneWidget);
      expect(repo.calls, ['transactions']);
    },
  );
  testWidgets(
    'pending response after disposal cannot update the record screen',
    (tester) async {
      final repo = RecordsWorkspaceFixture()
        ..delayedTransactions = Completer<Map<String, dynamic>>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RecordRegisterScreen(
              repository: repo,
              kind: RecordKind.transactions,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      repo.delayedTransactions!.complete({'rows': []});
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
