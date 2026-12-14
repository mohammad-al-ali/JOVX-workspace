import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/shell/admin_shell.dart';

void main() {
  group('Admin capability contract', () {
    test('official login allow-list is unchanged', () {
      const superAdmin = AdminIdentity(role: 'super_admin', userId: '1');
      const admin = AdminIdentity(role: 'admin', userId: '1');
      const support = AdminIdentity(role: 'support', userId: '1');
      const partnerOps = AdminIdentity(role: 'partner_ops', userId: '1');
      const finance = AdminIdentity(role: 'finance', userId: '1');
      const membershipOps = AdminIdentity(role: 'membership_ops', userId: '1');

      expect(superAdmin.isAllowed, isTrue);
      expect(admin.isAllowed, isTrue);
      expect(support.isAllowed, isTrue);
      expect(partnerOps.isAllowed, isFalse);
      expect(finance.isAllowed, isFalse);
      expect(membershipOps.isAllowed, isFalse);
    });

    test('support sees useful roots without commerce access', () {
      final access = AdminCapabilities.forRole('support');
      expect(access.hasOperations, isTrue);
      expect(access.hasMemberTools, isTrue);
      expect(access.hasCommerceTools, isFalse);
      expect(access.allows(AdminCapability.supportOperations), isTrue);
      expect(access.allows(AdminCapability.membersWrite), isFalse);
      expect(access.allows(AdminCapability.transactions), isTrue);
      expect(access.allows(AdminCapability.partners), isFalse);
    });

    test('admin keeps every existing Admin destination', () {
      final access = AdminCapabilities.forRole('admin');
      for (final destination in AdminDestinationId.values) {
        // Grocery, daily rewards and draws are hidden (owner decision 2026-12-14).
        expect(
          AdminDestinationRegistry.canOpen(destination, access),
          !AdminDestinationRegistry.isHidden(destination),
          reason: '$destination reachability for admin',
        );
      }
    });

    test('dormant UI role visibility remains compatible', () {
      final partnerOps = AdminCapabilities.forRole('partner_ops');
      expect(partnerOps.hasOperations, isTrue);
      expect(partnerOps.hasCommerceTools, isTrue);
      expect(partnerOps.hasMemberTools, isFalse);
      expect(partnerOps.allows(AdminCapability.ads), isTrue);

      final finance = AdminCapabilities.forRole('finance');
      expect(finance.hasOperations, isTrue);
      expect(finance.hasCommerceTools, isFalse);
      expect(finance.allows(AdminCapability.points), isTrue);

      final membershipOps = AdminCapabilities.forRole('membership_ops');
      expect(membershipOps.hasOperations, isTrue);
      expect(membershipOps.hasMemberTools, isTrue);
      expect(membershipOps.hasCommerceTools, isFalse);
    });
  });

  group('Admin destination contract', () {
    test('every destination has one round-trip wire ID', () {
      final wireIds = <String>{};
      for (final destination in AdminDestinationId.values) {
        final wireId = AdminDestinationRegistry.wireIdOf(destination);
        expect(wireIds.add(wireId), isTrue, reason: 'duplicate $wireId');
        expect(
          AdminRouteIntent.fromPayload({'destination_id': wireId}).destination,
          AdminDestinationRegistry.isHidden(destination)
              ? AdminDestinationId.dashboard
              : destination,
          reason: wireId,
        );
      }
    });

    test('legacy action strings remain routable', () {
      final expected = <String, AdminDestinationId>{
        'store_orders': AdminDestinationId.storeOrders,
        'grocery_orders': AdminDestinationId.dashboard, // hidden
        'delivery_ops': AdminDestinationId.dashboard,
        'delivery': AdminDestinationId.dashboard,
        'support': AdminDestinationId.supportAll,
        'members': AdminDestinationId.members,
        'cards': AdminDestinationId.cards,
        'membership_review': AdminDestinationId.membershipReview,
        'activation_codes': AdminDestinationId.activationCodes,
        'partners': AdminDestinationId.partners,
        'store': AdminDestinationId.storeProducts,
        'catalog': AdminDestinationId.storeProducts,
        'grocery_admin': AdminDestinationId.dashboard, // hidden
        'more': AdminDestinationId.moreHub,
      };

      for (final entry in expected.entries) {
        expect(
          AdminRouteIntent.fromLegacyAction(entry.key).destination,
          entry.value,
          reason: entry.key,
        );
      }
    });

    test('push payload resolves exact contextual filters and tabs', () {
      final delivery = AdminRouteIntent.fromPayload({
        'action_type': 'delivery_ops',
        'filter': 'attention',
        'action_value': 'job-1',
      });
      expect(delivery.destination, AdminDestinationId.dashboard);
      expect(delivery.entityId, isEmpty);
      expect(
        AdminRouteIntent.fromPayload({
          'action_type': 'support',
          'status': 'waiting_support',
        }).destination,
        AdminDestinationId.supportWaiting,
      );
      expect(
        AdminRouteIntent.fromPayload({
          'action_type': 'grocery_admin',
          'tab': 'inventory',
        }).destination,
        AdminDestinationId.dashboard, // grocery is hidden
      );
      expect(
        AdminRouteIntent.fromPayload({
          'action_type': 'store',
          'tab': 'review',
        }).destination,
        AdminDestinationId.storeReview,
      );
      expect(
        AdminRouteIntent.fromPayload({
          'destination_id': 'activation_codes',
        }).destination,
        AdminDestinationId.activationCodes,
      );
    });

    test('page factory binds the requested filter or tab', () {
      final factory = File(
        'lib/features/shell/admin_destination_page_factory.dart',
      ).readAsStringSync();
      final membership = File(
        'lib/features/members/membership_review_screen.dart',
      ).readAsStringSync();

      expect(factory, isNot(contains("DeliveryOpsScreen")));
      expect(factory, contains("initialStatus: 'waiting_support'"));
      expect(factory, contains('initialTabIndex: 1'));
      expect(factory, contains('initialTabIndex: 2'));
      expect(membership, contains("String status = 'pending'"));
    });

    test('legacy operations routes land on home after removing the tab', () {
      for (final action in ['operations', 'ops', 'operations_hub']) {
        final intent = AdminRouteIntent.fromLegacyAction(action);
        expect(AdminDestinationRegistry.isRoot(intent.destination), isTrue);
        expect(
          AdminDestinationRegistry.rootOf(intent.destination),
          AdminRootSection.dashboard,
        );
      }
      for (final destination in [
        AdminDestinationId.storeOrders,
        AdminDestinationId.supportAll,
        AdminDestinationId.supportWaiting,
        AdminDestinationId.supportClosed,
      ]) {
        expect(
          AdminDestinationRegistry.rootOf(destination),
          AdminRootSection.dashboard,
        );
      }
    });

    test('leaf destinations retain the correct back-stack root', () {
      expect(
        AdminDestinationRegistry.rootOf(AdminDestinationId.groceryToday),
        AdminRootSection.dashboard,
      );
      expect(
        AdminDestinationRegistry.rootOf(AdminDestinationId.membershipReview),
        AdminRootSection.members,
      );
      expect(
        AdminDestinationRegistry.rootOf(AdminDestinationId.groceryInventory),
        AdminRootSection.commerce,
      );
      expect(
        AdminDestinationRegistry.rootOf(AdminDestinationId.transactions),
        AdminRootSection.more,
      );
    });
  });

  testWidgets('support shell omits the unavailable commerce tab', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AdminShell(
          repository: AdminRepository(),
          identity: const AdminIdentity(role: 'support', userId: 'support-1'),
          initialOverview: const {
            'stats': <String, dynamic>{},
            'operation_counts': <String, dynamic>{},
          },
          onLogout: () {},
        ),
      ),
    );
    await tester.pump();

    final labels = tester
        .widgetList<NavigationDestination>(find.byType(NavigationDestination))
        .map((destination) => destination.label)
        .toList();
    expect(labels, ['الرئيسية', 'الأعضاء', 'السجلات']);
    expect(labels, isNot(contains('الشركاء والمتجر')));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('admin shell merges operations into home and has four tabs', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AdminShell(
          repository: AdminRepository(),
          identity: const AdminIdentity(role: 'admin', userId: 'admin-1'),
          initialOverview: const {
            'stats': <String, dynamic>{},
            'operation_counts': <String, dynamic>{},
          },
          onLogout: () {},
        ),
      ),
    );
    await tester.pump();

    final labels = tester
        .widgetList<NavigationDestination>(find.byType(NavigationDestination))
        .map((destination) => destination.label)
        .toList();
    expect(labels.map((label)=>label.replaceAll('\n',' ')).toList(), ['الرئيسية', 'الأعضاء', 'الشركاء والمتجر', 'المكافآت', 'السجلات']);
    await tester.pumpWidget(const SizedBox());
  });

  test('hubs share one overview owner; Home queues fetch independently', () {
    final shell = File(
      'lib/features/shell/admin_shell.dart',
    ).readAsStringSync();
    final consumers = [
      File(
        'lib/features/members/member_management_hub.dart',
      ).readAsStringSync(),
    ];

    expect('AdminOverviewController('.allMatches(shell).length, 1);
    for (final source in consumers) {
      expect(source, contains('AdminOverviewController'));
      expect(source, isNot(contains("loadSection('overview')")));
    }
  });
}
