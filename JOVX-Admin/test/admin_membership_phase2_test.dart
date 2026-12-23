import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/core/state/admin_overview_controller.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/members/member_management_hub.dart';
import 'package:jovx_admin_flutter/features/members/members_screen.dart';
import 'package:jovx_admin_flutter/features/members/renewal_review_screen.dart';
import 'package:jovx_admin_flutter/features/renewal_requests/presentation/renewal_request_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'support/fake_renewal_requests.dart';

class MemberWorkspaceFixture implements AdminRepository {
  @override
  Future<Map<String,dynamic>> groceryOrderOperations() async => {'store': {'accepts_orders':true}, 'rows':[], 'active_rows':[]};
  @override
  Future<Map<String,dynamic>> loadSection(String section, {String query = ''}) async => {};

  final searchCalls = <Map<String, dynamic>>[];
  int cardsCalls = 0;
  bool fail = false;
  Completer<Map<String, dynamic>>? delayed;
  List<Map<String, dynamic>> memberRows = [
    {
      'id': 'member-1',
      'member_number': 'JVX-000123',
      'status': 'active',
      'membership_kind': 'primary',
      'plan_code': 'platinum',
      'expires_at': '2027-01-05T12:00:00Z',
      'profile': {'full_name': 'أحمد محمد', 'phone': '0939000001'},
    },
    {
      'id': 'member-2',
      'member_number': 'JVX-000124',
      'status': 'expired',
      'membership_kind': 'primary',
      'plan_code': 'platinum',
      'expires_at': '2026-10-01T12:00:00Z',
      'profile': {'full_name': 'سارة علي', 'phone': '0939000002'},
    },
  ];
  @override
  Future<Map<String, dynamic>> searchMembers({
    String query = '',
    String status = 'all',
    int offset = 0,
  }) async {
    searchCalls.add({'query': query, 'status': status, 'offset': offset});
    if (fail) throw const AdminApiException('NETWORK_TIMEOUT');
    if (query == 'old' && delayed != null) return delayed!.future;
    return {
      'rows': memberRows
          .where(
            (m) =>
                (status == 'all' || m['status'] == status) &&
                (query.isEmpty ||
                    query == 'new' ||
                    '${m['profile']}'.contains(query)),
          )
          .toList(),
      'has_more': false,
    };
  }

  @override
  Future<Map<String, dynamic>> memberDetails(String membershipId) async => {
    'membership': {...memberRows.first, 'id': membershipId},
    'profile': memberRows.first['profile'],
    'balance': {'savings_syp': 4250000, 'points_balance': 350},
    'cards': {
      'inventory': [],
      'member_cards': [
        {'id': 'card', 'card_public_id': 'JVX-DIGITAL-01', 'status': 'active'},
      ],
    },
    'family': [
      {
        'id': 'family',
        'status': 'pending',
        'invited_name': 'محمد أحمد',
        'invite_phone': '0939000003',
        'relation': 'ابن',
      },
    ],
    'transactions': [],
  };
  @override
  Future<Map<String, dynamic>> cards({
    String status = '',
    String query = '',
  }) async {
    cardsCalls++;
    return {
      'rows': [
        {
          'id': 'card',
          'inventory_ref': 'CARD-001',
          'status': 'ready',
          'code_type': 'printed',
          'member': {},
        },
      ],
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected ${invocation.memberName}');
}

/// The Spring renewal requests every test screen reads.
var renewalRequests = FakeRenewalRequests();

Future<void> show(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    ProviderScope(overrides: [renewalRequestRepositoryProvider.overrideWithValue(renewalRequests)], child: MaterialApp(
      theme: buildAdminTheme(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: child),
      ),
    )),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => renewalRequests = FakeRenewalRequests());
  testWidgets(
    'hub opens members directly, fetches only selected section, syncs it',
    (tester) async {
      final repo = MemberWorkspaceFixture(),
          key = GlobalKey<MemberManagementHubState>();
      final overview = AdminOverviewController(repository: repo);
      await show(
        tester,
        MemberManagementHub(
          key: key,
          overview: overview,
          capabilities: AdminCapabilities.forRole('admin'),
          onOpenDestination: (_) async {},
        ),
      );
      expect(find.text('أحمد محمد'), findsOneWidget);
      expect(repo.cardsCalls, 0);
      expect(renewalRequests.lists, 0);
      // Applications review, activation codes and invitations are deleted.
      expect(find.text('طلبات العضوية'), findsNothing);
      expect(find.text('طلبات جديدة'), findsNothing);
      expect(find.byTooltip('أدوات العضوية'), findsNothing);
      expect(find.text('إضافة عضو · رمز تفعيل'), findsNothing);
      expect(find.byKey(const Key('sell-membership')), findsOneWidget);
      await tester.tap(find.text('البطاقات'));
      await tester.pumpAndSettle();
      expect(repo.cardsCalls, 1);
      await key.currentState!.refresh();
      await tester.pumpAndSettle();
      expect(repo.cardsCalls, 2);
      await tester.tap(find.text('طلبات التجديد'));
      await tester.pumpAndSettle();
      expect(find.byType(RenewalReviewScreen), findsOneWidget);
      expect(renewalRequests.lists, 1);
      await key.currentState!.refresh();
      await tester.pumpAndSettle();
      expect(renewalRequests.lists, 2);
      await tester.pumpWidget(const SizedBox());
      overview.dispose();
    },
  );
  testWidgets('support cannot see issuing or review tools', (tester) async {
    final overview = AdminOverviewController(
          repository: MemberWorkspaceFixture(),
        );
    await show(
      tester,
      MemberManagementHub(
        overview: overview,
        capabilities: AdminCapabilities.forRole('support'),
        onOpenDestination: (_) async {},
      ),
    );
    expect(find.text('طلبات التجديد'), findsNothing);
    expect(find.byKey(const Key('sell-membership')), findsNothing);
    await tester.tap(find.text('أحمد محمد'));
    await tester.pumpAndSettle();
    expect(find.text('تعليق العضوية'), findsNothing);
    expect(find.text('طلبات تجديد هذا العضو'), findsNothing);
    await tester.tap(find.text('العائلة'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    overview.dispose();
  });
  testWidgets('older search response cannot overwrite newer search', (
    tester,
  ) async {
    final repo = MemberWorkspaceFixture()
      ..delayed = Completer<Map<String, dynamic>>();
    await show(tester, MembersScreen(repository: repo));
    await tester.enterText(find.byType(TextField), 'old');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField), 'new');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('أحمد محمد'), findsOneWidget);
    repo.delayed!.complete({'rows': []});
    await tester.pumpAndSettle();
    expect(find.text('أحمد محمد'), findsOneWidget);
    expect(repo.searchCalls.last['query'], 'new');
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('initial error does not report no members; retry restores list', (
    tester,
  ) async {
    final repo = MemberWorkspaceFixture()..fail = true;
    await show(tester, MembersScreen(repository: repo));
    expect(find.text('لا توجد عضويات مطابقة للبحث والتصفية'), findsNothing);
    repo.fail = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('أحمد محمد'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('member file shows digital cards and scopes renewal requests', (
    tester,
  ) async {
    final repo = MemberWorkspaceFixture();
    await show(
      tester,
      MemberDetailsScreen(
        repository: repo,
        membershipId: 'member-1',
        canWrite: true,
        canReview: true,
      ),
    );
    await tester.tap(find.text('البطاقة'));
    await tester.pumpAndSettle();
    expect(find.text('JVX-DIGITAL-01'), findsOneWidget);
    await tester.tap(find.text('البيانات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('طلبات تجديد هذا العضو'));
    await tester.pumpAndSettle();
    expect(find.byType(RenewalReviewScreen), findsOneWidget);
    expect(renewalRequests.lastMemberNumber, 'JVX-000123');
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('the family tab lists the family and offers no invitation', (
    tester,
  ) async {
    await show(
      tester,
      MemberDetailsScreen(
        repository: MemberWorkspaceFixture(),
        membershipId: 'member-1',
        canWrite: true,
      ),
    );
    await tester.tap(find.text('العائلة'));
    await tester.pumpAndSettle();
    expect(find.text('محمد أحمد'), findsOneWidget);
    expect(find.text('إضافة فرد للعائلة'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
