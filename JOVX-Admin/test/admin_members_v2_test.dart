import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/features/members/member_management_v2_model.dart';

void main() {
  const snapshot = <String, dynamic>{
    'stats': <String, dynamic>{
      'members': 51,
      'active_members': 47,
    },
    'operation_counts': <String, dynamic>{
      'membership_renewal_pending': 0,
    },
    'meta': <String, dynamic>{
      'generated_at': '2026-09-08T12:00:00.000Z',
      'operation_counts_partial': false,
    },
  };

  group('Members V2 presentation contract', () {
    test('admin sees decision-first member destinations', () {
      final model = MemberManagementV2Model.fromOverview(
        snapshot: snapshot,
        capabilities: AdminCapabilities.forRole('admin'),
        refreshing: false,
        error: '',
      );

      expect(model.totalMembers, 51);
      expect(model.activeMembers, 47);
      expect(model.pendingRenewals, 0);
      expect(
        model.items.map((item) => item.destination).toList(),
        [
          AdminDestinationId.membershipRenewals,
          AdminDestinationId.members,
          AdminDestinationId.cards,
        ],
      );
      expect(model.primaryItem, isNull);
    });

    test('support only receives read destinations and no decision count', () {
      final capabilities = AdminCapabilities.forRole('support');
      final model = MemberManagementV2Model.fromOverview(
        snapshot: snapshot,
        capabilities: capabilities,
        refreshing: false,
        error: '',
      );

      expect(model.pendingRenewals, isNull);
      expect(model.primaryItem, isNull);
      expect(
        model.items.map((item) => item.destination).toList(),
        [AdminDestinationId.members, AdminDestinationId.cards],
      );
      for (final item in model.items) {
        expect(AdminDestinationRegistry.canOpen(item.destination, capabilities), isTrue);
      }
    });

    test('health distinguishes loading, partial, stale, and unavailable', () {
      MemberHubHealth health({
        Map<String, dynamic> data = const {},
        bool refreshing = false,
        String error = '',
      }) {
        return MemberManagementV2Model.fromOverview(
          snapshot: data,
          capabilities: AdminCapabilities.forRole('admin'),
          refreshing: refreshing,
          error: error,
        ).health;
      }

      expect(health(), MemberHubHealth.loading);
      expect(health(error: 'offline'), MemberHubHealth.unavailable);
      expect(health(data: snapshot), MemberHubHealth.synced);
      expect(health(data: snapshot, refreshing: true), MemberHubHealth.loading);
      expect(health(data: snapshot, error: 'offline'), MemberHubHealth.stale);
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
        MemberHubHealth.partial,
      );
    });
  });
}
