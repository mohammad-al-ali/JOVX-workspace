import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/members/member_management_v2_model.dart';
import 'package:jovx_admin_flutter/features/members/members_screen.dart';

void main() {
  const snapshot = <String, dynamic>{
    'stats': <String, dynamic>{
      'members': 51,
      'active_members': 47,
      'active_activation_codes': 3,
    },
    'operation_counts': <String, dynamic>{
      'membership_pending': 4,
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
      expect(model.pendingApplications, 4);
      expect(model.activeActivationCodes, 3);
      expect(
        model.items.map((item) => item.destination).toList(),
        [
          AdminDestinationId.membershipReview,
          AdminDestinationId.membershipRenewals,
          AdminDestinationId.members,
          AdminDestinationId.cards,
          AdminDestinationId.activationCodes,
        ],
      );
      expect(model.primaryItem?.destination, AdminDestinationId.membershipReview);
    });

    test('support only receives read destinations and no decision count', () {
      final capabilities = AdminCapabilities.forRole('support');
      final model = MemberManagementV2Model.fromOverview(
        snapshot: snapshot,
        capabilities: capabilities,
        refreshing: false,
        error: '',
      );

      expect(model.pendingApplications, 0);
      expect(model.activeActivationCodes, 0);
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

    test('member status filters preserve exact backend statuses', () {
      final rows = <Map<String, dynamic>>[
        {'id': '1', 'status': 'active'},
        {'id': '2', 'status': 'suspended'},
        {'id': '3', 'status': 'expired'},
        {'id': '4', 'status': 'cancelled'},
      ];

      expect(filterMemberRows(rows, MemberListFilter.all).length, 4);
      expect(filterMemberRows(rows, MemberListFilter.active).single['id'], '1');
      expect(filterMemberRows(rows, MemberListFilter.suspended).single['id'], '2');
      expect(filterMemberRows(rows, MemberListFilter.expired).single['id'], '3');
      expect(filterMemberRows(rows, MemberListFilter.other).single['id'], '4');
    });

    test('duplicate integrity detection reports source rows without deduping', () {
      final rows = <Map<String, dynamic>>[
        {
          'id': 'membership-a',
          'member_number': 'JVX-0000006',
          'status': 'active',
          'profile': {'phone': '0999 111 222'},
        },
        {
          'id': 'membership-b',
          'member_number': 'JVX-0000006',
          'status': 'active',
          'profile': {'phone': '0999 111 222'},
        },
      ];

      final duplicates = memberDuplicateCounts(rows);
      expect(duplicates['member:JVX-0000006'], 2);
      expect(filterMemberRows(rows, MemberListFilter.all).length, 2);
    });
  });

  testWidgets('read-only member list hides write actions and filters the server query', (
    tester,
  ) async {
    final repository = _MembersRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MembersScreen(repository: repository, canWrite: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('عضو فعال'), findsOneWidget);
    expect(find.text('عضو معلق'), findsOneWidget);
    expect(find.byType(PopupMenuButton<String>), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'معلقة'));
    await tester.pumpAndSettle();
    expect(find.text('عضو فعال'), findsNothing);
    expect(find.text('عضو معلق'), findsOneWidget);
  });
}

class _MembersRepository extends Fake implements AdminRepository {
  @override
  Future<Map<String, dynamic>> searchMembers({String query = '', String status = 'all', int offset = 0}) async {
    return {
      'rows': [
        if (status == 'all' || status == 'active') {
          'id': 'membership-1',
          'member_number': 'JVX0001',
          'status': 'active',
          'profile': {'full_name': 'عضو فعال', 'phone': '111'},
          'balance': {'savings_syp': 0, 'points_balance': 10},
        },
        if (status == 'all' || status == 'suspended') {
          'id': 'membership-2',
          'member_number': 'JVX0002',
          'status': 'suspended',
          'profile': {'full_name': 'عضو معلق', 'phone': '222'},
          'balance': {'savings_syp': 0, 'points_balance': 0},
        },
      ],
    };
  }
}
