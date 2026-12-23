import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/account_deletion/account_deletions_screen.dart';
import 'package:jovx_admin_flutter/features/records/oversight_v2_model.dart';
import 'package:jovx_admin_flutter/features/shell/admin_destination_page_factory.dart';

void main() {
  const transactions = <String, dynamic>{
    'rows': <Map<String, dynamic>>[
      {
        'id': 'tx-1',
        'member_name': 'ناصيف',
        'partner_name': 'شريك أول',
        'status': 'confirmed',
        'gross_syp': 10000,
        'discount_syp': 1500,
      },
      {
        'id': 'tx-2',
        'member_name': 'محمد',
        'partner_name': 'شريك ثانٍ',
        'status': 'confirmed',
        'gross_syp': 20000,
        'discount_syp': 2500,
        'reversal': <String, dynamic>{'reason': 'تصحيح'},
      },
    ],
  };
  const audit = <String, dynamic>{
    'rows': <Map<String, dynamic>>[
      {
        'action': 'store.product.review.approved',
        'entity_type': 'store_product',
        'entity_id': 'p-1',
      },
      {
        'action': 'membership.suspended',
        'entity_type': 'membership',
        'entity_id': 'm-1',
      },
      {
        'action': 'delivery.manual_requeue',
        'entity_type': 'delivery_job',
        'entity_id': 'd-1',
      },
    ],
  };

  group('Oversight record filters', () {
    test('transaction search and reversal filter use loaded rows only', () {
      final rows = List<Map<String, dynamic>>.from(
        transactions['rows']! as List,
      );
      expect(
        filterTransactionRecords(
          rows,
          filter: TransactionRecordFilter.reversed,
        ).map((row) => row['id']),
        ['tx-2'],
      );
      expect(
        filterTransactionRecords(rows, query: 'ناصيف').single['id'],
        'tx-1',
      );
    });

    test('audit categories and Arabic labels remain deterministic', () {
      final rows = List<Map<String, dynamic>>.from(audit['rows']! as List);
      expect(
        filterAuditRecords(rows, filter: AuditRecordFilter.commerce).length,
        1,
      );
      expect(
        filterAuditRecords(rows, filter: AuditRecordFilter.members).length,
        1,
      );
      expect(
        filterAuditRecords(rows, filter: AuditRecordFilter.system).length,
        1,
      );
      expect(
        auditActionArabic('store.product.review.approved'),
        'الموافقة على نشر منتج',
      );
      expect(
        auditActionArabic('store.suborder.status_changed_v2'),
        'تغيير حالة طلب متجر',
      );
      expect(auditActionArabic('support.closed'), 'إغلاق تذكرة دعم');
      expect(auditEntityArabic('store_suborder'), 'طلب متجر');
      expect(auditEntityArabic('support_ticket'), 'تذكرة دعم');
    });
  });

  test('page factory binds the pending deletion filter', () {
    final page = AdminDestinationPageFactory.build(
      intent: const AdminRouteIntent(
        AdminDestinationId.accountDeletions,
        payload: {'initial_status': 'processing'},
      ),
      repository: _OversightRepository(),
      role: 'admin',
      capabilities: AdminCapabilities.forRole('admin'),
    );

    expect(page, isA<AccountDeletionsScreen>());
    expect((page! as AccountDeletionsScreen).initialStatus, 'processing');
  });
}

class _OversightRepository extends Fake implements AdminRepository {
  @override
  Future<Map<String, dynamic>> pointsOverview() async => const {
        'config': <String, dynamic>{'enabled': false},
        'campaigns': <Map<String, dynamic>>[],
      };

  @override
  Future<Map<String, dynamic>> dailyRewardsOverview() async => const {
        'program': <String, dynamic>{'enabled': false},
        'health': <String, dynamic>{
          'default_campaign_ready': false,
          'fallback_ready': false,
        },
      };

  @override
  Future<Map<String, dynamic>> rewardsOverview() async =>
      const {'cycles': <Map<String, dynamic>>[]};

  @override
  Future<Map<String, dynamic>> adsOverview() async => const {
        'runtime_enabled': false,
        'campaigns': <Map<String, dynamic>>[],
      };

  @override
  Future<Map<String, dynamic>> transactions() async => const {
        'rows': <Map<String, dynamic>>[
          {
            'id': 'tx-1',
            'member_name': 'ناصيف',
            'partner_name': 'شريك أول',
            'status': 'confirmed',
            'gross_syp': 10000,
            'discount_syp': 1500,
          },
          {
            'id': 'tx-2',
            'member_name': 'محمد',
            'partner_name': 'شريك ثانٍ',
            'status': 'confirmed',
            'gross_syp': 20000,
            'discount_syp': 2500,
            'reversal': <String, dynamic>{'reason': 'تصحيح'},
          },
        ],
      };

  @override
  Future<Map<String, dynamic>> audit() async => const {
        'rows': <Map<String, dynamic>>[
          {
            'action': 'store.product.review.approved',
            'entity_type': 'store_product',
            'entity_id': 'p-1',
          },
          {
            'action': 'membership.suspended',
            'entity_type': 'membership',
            'entity_id': 'm-1',
          },
          {
            'action': 'delivery.manual_requeue',
            'entity_type': 'delivery_job',
            'entity_id': 'd-1',
          },
        ],
      };

  @override
  Future<Map<String, dynamic>> accountDeletions({
    String status = 'pending',
  }) async => const {
        'rows': <Map<String, dynamic>>[
          {'id': 'delete-1', 'status': 'pending'},
          {'id': 'delete-2', 'status': 'pending'},
          {'id': 'delete-3', 'status': 'processing'},
          {'id': 'delete-4', 'status': 'completed'},
        ],
      };
}
