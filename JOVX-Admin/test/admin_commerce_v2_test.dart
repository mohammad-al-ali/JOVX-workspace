import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/commerce/commerce_management_v2_model.dart';
import 'package:jovx_admin_flutter/features/partners/partners_screen.dart';
import 'package:jovx_admin_flutter/features/shell/admin_destination_page_factory.dart';

void main() {
  const partners = <String, dynamic>{
    'rows': <Map<String, dynamic>>[
      {'id': 'p1', 'name': 'شريك أول', 'status': 'active'},
    ],
    'summary': <String, dynamic>{'total': 12, 'active': 9},
    'meta': <String, dynamic>{'total_count': 12},
  };
  const pendingPartners = <String, dynamic>{
    'rows': <Map<String, dynamic>>[
      {'id': 'p2', 'name': 'شريك جديد', 'status': 'pending_approval'},
    ],
    'meta': <String, dynamic>{'total_count': 2},
  };
  const review = <String, dynamic>{
    'pending': <Map<String, dynamic>>[
      {'id': 'product-1'},
      {'id': 'product-2'},
      {'id': 'product-3'},
    ],
  };

  group('Partners & Commerce V2 presentation contract', () {
    test('admin receives decision-first, precisely routed workspaces', () {
      final model = CommerceManagementV2Model.fromResponses(
        partners: partners,
        pendingPartnerResponse: pendingPartners,
        productReview: review,
        capabilities: AdminCapabilities.forRole('admin'),
        loading: false,
        hasLoaded: true,
        failedScopes: 0,
        requestedScopes: 3,
      );

      expect(model.totalPartners, 12);
      expect(model.activePartners, 9);
      expect(model.pendingPartners, 2);
      expect(model.pendingProducts, 3);
      expect(model.pendingDecisionCount, 5);
      expect(model.primaryItem?.action, CommerceHubAction.partnerReview);
      expect(model.primaryItem?.destination, AdminDestinationId.partners);
      expect(model.primaryItem?.payload['initial_status'], 'pending_approval');
      expect(
        model.items.map((item) => item.action),
        [
          CommerceHubAction.partnerReview,
          CommerceHubAction.storeReview,
          CommerceHubAction.partnersDirectory,
          CommerceHubAction.storeProducts,
          CommerceHubAction.storeInventory,
          CommerceHubAction.groceryProducts,
          CommerceHubAction.groceryInventory,
          CommerceHubAction.groceryManagement,
        ],
      );
    });

    test('support receives no commerce tools or hidden metrics', () {
      final model = CommerceManagementV2Model.fromResponses(
        partners: partners,
        pendingPartnerResponse: pendingPartners,
        productReview: review,
        capabilities: AdminCapabilities.forRole('support'),
        loading: false,
        hasLoaded: true,
        failedScopes: 0,
        requestedScopes: 0,
      );

      expect(model.items, isEmpty);
      expect(model.totalPartners, 0);
      expect(model.pendingDecisionCount, 0);
    });

    test('partial and stale responses remain distinguishable', () {
      CommerceHubHealth health(int failed, int requested) {
        return CommerceManagementV2Model.fromResponses(
          partners: partners,
          pendingPartnerResponse: pendingPartners,
          productReview: review,
          capabilities: AdminCapabilities.forRole('admin'),
          loading: false,
          hasLoaded: true,
          failedScopes: failed,
          requestedScopes: requested,
        ).health;
      }

      expect(health(0, 3), CommerceHubHealth.synced);
      expect(health(1, 3), CommerceHubHealth.partial);
      expect(health(3, 3), CommerceHubHealth.stale);
    });

    test('destination factory passes the requested partner status', () {
      final page = AdminDestinationPageFactory.build(
        intent: const AdminRouteIntent(
          AdminDestinationId.partners,
          payload: {'initial_status': 'pending_approval'},
        ),
        repository: AdminRepository(),
        role: 'admin',
        capabilities: AdminCapabilities.forRole('admin'),
      ) as Scaffold;
      final body = page.body! as PartnersScreen;

      expect(body.initialStatus, 'pending_approval');
    });
  });

}
