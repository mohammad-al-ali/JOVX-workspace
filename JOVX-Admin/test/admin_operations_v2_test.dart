import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/core/state/admin_overview_controller.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/operations/admin_operations_screen.dart';
import 'package:jovx_admin_flutter/features/operations/admin_operations_v2_model.dart';

void main() {
  const snapshot = <String, dynamic>{
    'operation_counts': <String, dynamic>{
      'store_open': 8,
      'grocery_open': 5,
      'delivery_attention': 1,
      'delivery_active': 4,
      'membership_pending': 3,
      'support_pending': 9,
    },
    'meta': <String, dynamic>{
      'generated_at': '2026-09-08T10:00:00.000Z',
      'operation_counts_partial': false,
    },
  };

  group('Operations V2 presentation contract', () {
    test('admin lanes are permission-filtered and priority-sorted', () {
      final model = AdminOperationsV2Model.fromOverview(
        snapshot: snapshot,
        capabilities: AdminCapabilities.forRole('admin'),
        refreshing: false,
        error: '',
      );

      expect(
        model.items.map((item) => item.destination).toList(),
        [
          AdminDestinationId.supportWaiting,
          AdminDestinationId.storeOrders,
          AdminDestinationId.groceryToday,
        ],
      );
      expect(model.items.map((item) => item.count).toList(), [9, 8, 5]);
      expect(model.urgentLaneCount, 0);
      expect(model.followUpLaneCount, 3);
      expect(model.stableLaneCount, 0);
      expect(model.pendingLaneCount, 3);
      expect(model.primaryItem?.destination, AdminDestinationId.supportWaiting);
    });

    test('filters operate on lanes without summing entity counts', () {
      final model = AdminOperationsV2Model.fromOverview(
        snapshot: snapshot,
        capabilities: AdminCapabilities.forRole('admin'),
        refreshing: false,
        error: '',
      );

      expect(model.filterCount(AdminOperationsFilter.all), 3);
      expect(model.filterCount(AdminOperationsFilter.urgent), 0);
      expect(model.filterCount(AdminOperationsFilter.followUp), 3);
      expect(model.filterCount(AdminOperationsFilter.stable), 0);
      expect(
        model.filtered(AdminOperationsFilter.followUp).map((item) => item.destination),
        [
          AdminDestinationId.supportWaiting,
          AdminDestinationId.storeOrders,
          AdminDestinationId.groceryToday,
        ],
      );
    });

    test('support sees only its allowed operation lane', () {
      final model = AdminOperationsV2Model.fromOverview(
        snapshot: snapshot,
        capabilities: AdminCapabilities.forRole('support'),
        refreshing: false,
        error: '',
      );

      expect(model.items.length, 1);
      expect(model.items.single.destination, AdminDestinationId.supportWaiting);
      expect(model.items.single.count, 9);
    });

    test('legacy delivery counts do not create operation lanes', () {
      final model = AdminOperationsV2Model.fromOverview(
        snapshot: {
          ...snapshot,
          'operation_counts': {
            ...(snapshot['operation_counts'] as Map<String, dynamic>),
            'delivery_attention': 0,
            'delivery_active': 7,
            'support_pending': 0,
            'store_open': 0,
            'grocery_open': 0,
          },
        },
        capabilities: AdminCapabilities.forRole('admin'),
        refreshing: false,
        error: '',
      );

      expect(model.items.length, 3);
      expect(model.stableLaneCount, 3);
      expect(model.items.every((item) => item.count == 0), isTrue);
      expect(model.pendingLaneCount, 0);
      expect(model.primaryItem, isNull);
    });

    test('health reports loading, partial, stale, and unavailable states', () {
      AdminOperationsHealth health({
        Map<String, dynamic> data = const {},
        bool refreshing = false,
        String error = '',
      }) {
        return AdminOperationsV2Model.fromOverview(
          snapshot: data,
          capabilities: AdminCapabilities.forRole('admin'),
          refreshing: refreshing,
          error: error,
        ).health;
      }

      expect(health(), AdminOperationsHealth.loading);
      expect(health(error: 'offline'), AdminOperationsHealth.unavailable);
      expect(health(data: snapshot), AdminOperationsHealth.synced);
      expect(
        health(data: snapshot, refreshing: true),
        AdminOperationsHealth.loading,
      );
      expect(
        health(data: snapshot, error: 'offline'),
        AdminOperationsHealth.stale,
      );
      expect(
        health(
          data: {
            ...snapshot,
            'meta': {
              ...(snapshot['meta'] as Map<String, dynamic>),
              'operation_counts_partial': true,
            },
          },
        ),
        AdminOperationsHealth.partial,
      );
    });
  });

  testWidgets('primary action opens the highest priority active destination', (tester) async {
    final controller = AdminOverviewController(
      repository: AdminRepository(),
      initial: snapshot,
    );
    AdminRouteIntent? opened;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminOperationsScreen(
            overview: controller,
            capabilities: AdminCapabilities.forRole('admin'),
            onOpenDestination: (intent) async {
              opened = intent;
            },
          ),
        ),
      ),
    );

    expect(find.text('3 مسارات تحتاج متابعة'), findsOneWidget);
    expect(find.text('بيانات العمليات متزامنة'), findsOneWidget);
    expect(find.text('عاجل 0'), findsNWidgets(2));
    await tester.tap(find.text('فتح الأولوية الآن'));
    await tester.pump();
    expect(opened?.destination, AdminDestinationId.supportWaiting);

    await tester.tap(find.widgetWithText(ChoiceChip, 'عاجل 0'));
    await tester.pump();
    expect(find.text('رحلات تحتاج تدخل'), findsNothing);
    expect(find.text('خدمة العملاء'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
