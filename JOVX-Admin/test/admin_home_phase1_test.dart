import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/access/admin_feature_visibility.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/presentation/admin_notification_bell.dart';
import 'package:jovx_admin_flutter/features/dashboard/dashboard_screen.dart';
import 'package:jovx_admin_flutter/features/dashboard/home_work_controller.dart';
import 'package:jovx_admin_flutter/features/partner_logo_review/domain/partner_logo_review.dart';
import 'package:jovx_admin_flutter/features/partner_logo_review/partner_logo_review_providers.dart';
import 'package:jovx_admin_flutter/features/partner_wallets/partner_wallets_providers.dart';
import 'package:jovx_admin_flutter/features/product_review/product_review_providers.dart';
import 'package:jovx_admin_flutter/features/renewal_requests/presentation/renewal_request_providers.dart';
import 'package:jovx_admin_flutter/features/shell/admin_account_screen.dart';
import 'package:jovx_admin_flutter/features/shell/admin_shell.dart';
import 'package:jovx_admin_flutter/features/support/domain/support.dart';
import 'package:jovx_admin_flutter/features/support/support_providers.dart';

import 'features/partner_wallets/partner_wallets_fakes.dart';
import 'features/support/support_fakes.dart';
import 'support/fake_product_review.dart';
import 'support/fake_renewal_requests.dart';

class HomeRepository implements AdminRepository {
  int groceries = 0, stores = 0, older = 0;
  final supportTickets = FakeAdminSupportRepository();
  int get tickets => supportTickets.listCalls;
  Completer<Map<String, dynamic>>? pending;
  bool fail = false;
  Map<String, dynamic> groceryData = {
    'store': {'accepts_orders': true},
    'rows': [
      {
        'id': 'closed',
        'order_number': 'DHC-CLOSED',
        'status': 'delivered',
        'created_at': '2026-10-04T10:00:00Z',
      },
    ],
    'active_rows': [
      {
        'id': 'new',
        'order_number': 'DHC-NEW',
        'status': 'placed',
        'created_at': '2026-09-01T10:00:00Z',
        'estimated_total_syp': 2500000,
        'address_snapshot': {
          'recipient_name': 'أحمد محمد',
          'area': 'المزة',
          'street': 'الشارع الرئيسي',
        },
        'items': [
          {
            'id': 'bread',
            'status': 'reserved',
            'requested_quantity': 2,
            'product_name_snapshot': 'خبز طازج',
          },
        ],
      },
      {
        'estimated_total_syp': 1800000,
        'id': 'working',
        'order_number': 'DHC-WORKING',
        'status': 'picking',
        'created_at': '2026-10-05T10:00:00Z',
        'address_snapshot': {
          'delivery_channel': 'whatsapp',
          'recipient_name': 'سارة علي',
        },
        'items': [
          {
            'id': 'milk',
            'status': 'picking',
            'requested_quantity': 1,
            'product_name_snapshot': 'حليب',
          },
        ],
      },
    ],
  };
  @override
  Future<Map<String, dynamic>> groceryOrderOperations() async {
    groceries++;
    if (fail) throw const AdminApiException('NETWORK_TIMEOUT');
    return pending?.future ?? groceryData;
  }

  @override
  Future<Map<String, dynamic>> orders({String section = 'all'}) async {
    stores++;
    if (fail) throw const AdminApiException('NETWORK_TIMEOUT');
    return {
      'orders': [
        {
          'id': 'new',
          'order_number': 'ORD-NEW',
          'status': 'placed',
          'created_at': '2026-09-01T10:00:00Z',
          'suborders': [
            {'id': 'new-part', 'seller_type': 'jovx', 'status': 'placed'},
          ],
        },
        {
          'id': 'closed',
          'order_number': 'ORD-CLOSED',
          'status': 'delivered',
          'created_at': '2026-10-04T10:00:00Z',
          'suborders': [
            {'id': 'closed-part', 'seller_type': 'jovx', 'status': 'delivered'},
          ],
        },
      ],
      'has_more': true,
    };
  }

  @override
  Future<Map<String, dynamic>> olderOrders(
    int offset, {
    String section = 'all',
  }) async {
    older++;
    return {'orders': [], 'has_more': false};
  }

  @override
  Future<Map<String, dynamic>> loadSection(
    String section, {
    String query = '',
  }) async => {};
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected ${invocation.memberName}');
}

/// One open and one closed conversation for the support queue of Home.
HomeRepository withTickets() => HomeRepository()
  ..supportTickets.tickets.addAll([
    supportSummary(id: 'open', subject: 'OPEN-TICKET'),
    supportSummary(
      id: 'closed',
      subject: 'CLOSED-TICKET',
      status: SupportTicketStatus.closed,
    ),
  ]);

class _NoLogos extends Fake implements LogoReviewRepository {
  @override
  Future<List<PendingLogo>> pending() async => const [];
}

Future<void> showHome(
  WidgetTester tester,
  HomeRepository repo, {
  String role = 'admin',
  bool active = true,
  bool historyOnly = false,
  GlobalKey<DashboardScreenState>? key,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        adminSupportRepositoryProvider.overrideWithValue(repo.supportTickets),
      ],
      child: MaterialApp(
        theme: buildAdminTheme(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: DashboardScreen(
              key: key,
              repository: repo,
              capabilities: AdminCapabilities.forRole(role),
              active: active,
              historyOnly: historyOnly,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test(
    'deduplicates polling; action refresh fetches a newer snapshot',
    () async {
      final repo = HomeRepository()
        ..pending = Completer<Map<String, dynamic>>();
      final controller = HomeWorkController(
        repo,
        support: () => repo.supportTickets,
      );
      final first = controller.refresh(HomeWorkSection.grocery);
      final duplicate = controller.refresh(HomeWorkSection.grocery);
      final afterAction = controller.refresh(
        HomeWorkSection.grocery,
        afterAction: true,
      );
      expect(repo.groceries, 1);
      repo.pending!.complete(repo.groceryData);
      repo.pending = null;
      await Future.wait([first, duplicate, afterAction]);
      expect(repo.groceries, 2);
      expect(controller.busy(HomeWorkSection.grocery), isFalse);
      controller.dispose();
    },
  );
  test(
    'failure retains successful data; first failure has no snapshot',
    () async {
      final repo = HomeRepository()..fail = true;
      final controller = HomeWorkController(
        repo,
        support: () => repo.supportTickets,
      );
      await controller.refresh(HomeWorkSection.grocery);
      expect(controller.snapshots, isEmpty);
      expect(controller.errors, isNotEmpty);
      repo.fail = false;
      await controller.refresh(HomeWorkSection.grocery);
      repo.fail = true;
      await controller.refresh(HomeWorkSection.grocery);
      expect(
        homeRows(
          HomeWorkSection.grocery,
          controller.snapshots[HomeWorkSection.grocery]!,
        ).length,
        3,
      );
      expect(controller.errors, isNotEmpty);
      controller.dispose();
    },
  );
  test('filters retain old work and mixed store suborder states', () {
    final old =
        HomeRepository().groceryData['active_rows'][0] as Map<String, dynamic>;
    expect(homeMatches(HomeWorkSection.grocery, old, 'active'), isTrue);
    expect(homeMatches(HomeWorkSection.grocery, old, 'new'), isTrue);
    final mixed = {
      'status': 'processing',
      'suborders': [
        {'status': 'ready'},
        {'status': 'preparing'},
      ],
    };
    expect(homeMatches(HomeWorkSection.generalStore, mixed, 'ready'), isTrue);
    expect(homeMatches(HomeWorkSection.generalStore, mixed, 'preparing'), isTrue);
    expect(
      homeMatches(HomeWorkSection.generalStore, {
        ...mixed,
        'status': 'cancelled',
      }, 'ready'),
      isFalse,
    );
  });
  testWidgets(
    'home displays all pending work without section or status filters',
    (tester) async {
      final repo = HomeRepository();
      await showHome(tester, repo);
      // Grocery is hidden: the home opens on the points store queue.
      expect(repo.groceries, 0);
      expect(repo.stores, 1);
      expect(repo.tickets, 0);
      expect(find.textContaining('ORD-NEW'), findsOneWidget);
      expect(find.textContaining('ORD-CLOSED'), findsNothing);
      expect(find.textContaining('DHC-'), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.text('الطلبات وخدمة العملاء في مكان واحد'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
    skip: !AdminFeatureVisibility.generalStore,
  );
  testWidgets('home displays the open conversations without filters', (
    tester,
  ) async {
    final repo = withTickets();
    await showHome(tester, repo, role: 'support');
    expect(repo.tickets, 1);
    expect(find.text('OPEN-TICKET'), findsOneWidget);
    expect(find.text('CLOSED-TICKET'), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('history keeps closed orders accessible outside home', (
    tester,
  ) async {
    final repo = HomeRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardScreen(
            repository: repo,
            capabilities: AdminCapabilities.forRole('admin'),
            historyOnly: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('ORD-CLOSED'), findsOneWidget);
    expect(find.textContaining('ORD-NEW'), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);
    await tester.pump(const Duration(seconds: 16));
    expect(repo.stores, 1);
    expect(repo.groceries, 0);
    await tester.pumpWidget(const SizedBox());
  }, skip: !AdminFeatureVisibility.generalStore);
  testWidgets('history keeps closed conversations accessible outside home', (
    tester,
  ) async {
    final repo = withTickets();
    await showHome(tester, repo, role: 'support', historyOnly: true);
    expect(find.text('CLOSED-TICKET'), findsOneWidget);
    expect(find.text('OPEN-TICKET'), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);
    await tester.pump(const Duration(seconds: 16));
    expect(repo.tickets, 1);
    expect(repo.stores, 0);
    expect(repo.groceries, 0);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('support cannot see or fetch order queues', (tester) async {
    final repo = HomeRepository();
    await showHome(tester, repo, role: 'support');
    expect(find.text('دكان الحارة'), findsNothing);
    expect(find.text('متجر النقاط'), findsNothing);
    expect(repo.groceries, 0);
    expect(repo.stores, 0);
    expect(repo.tickets, 1);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('polls stop when Home is inactive or another route covers it', (
    tester,
  ) async {
    final repo = HomeRepository();
    final key = GlobalKey<DashboardScreenState>();
    await showHome(tester, repo, role: 'support', key: key);
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(repo.tickets, 2);
    final navigator = Navigator.of(
      tester.element(find.byType(DashboardScreen)),
    );
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('detail')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 16));
    expect(repo.tickets, 2);
    navigator.pop();
    await tester.pumpAndSettle();
    await showHome(tester, repo, role: 'support', key: key, active: false);
    await tester.pump(const Duration(seconds: 16));
    expect(repo.tickets, 2);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('initial error has retry and never claims an empty queue', (
    tester,
  ) async {
    final repo = withTickets()
      ..supportTickets.failNext = const SupportFailure(
        SupportFailureKind.network,
      );
    await showHome(tester, repo, role: 'support');
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(find.text('لا توجد مهام معلّقة حالياً'), findsNothing);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('OPEN-TICKET'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'original brand and left toolbar work on narrow screen with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 850);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = withTickets();
      // Reads of the queue under the summary: the general store's while it is
      // shown, the conversations otherwise.
      int queueReads() => AdminFeatureVisibility.generalStore
          ? repo.stores
          : repo.supportTickets.calls.where((c) => c == 'list:ALL').length;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminSupportRepositoryProvider.overrideWithValue(
              repo.supportTickets,
            ),
            productReviewRepositoryProvider.overrideWithValue(
              FakeProductReview(),
            ),
            renewalRequestRepositoryProvider.overrideWithValue(
              FakeRenewalRequests(),
            ),
            // A sync waits for every Home count, this one included.
            logoReviewRepositoryProvider.overrideWithValue(_NoLogos()),
            partnerWalletRepositoryProvider.overrideWithValue(
              FakePartnerWallets(),
            ),
          ],
          child: MaterialApp(
            theme: buildAdminTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: AdminShell(
                repository: repo,
                identity: const AdminIdentity(
                  role: 'admin',
                  userId: 'test-admin',
                ),
                initialOverview: const {'stats': {}},
                onLogout: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(queueReads(), 1);
      expect(
        find.image(const AssetImage('assets/branding/app_icon.png')),
        findsOneWidget,
      );
      // As in the member app: the account at the right corner, the bell at
      // the left.
      expect(tester.getCenter(find.byTooltip('حسابي')).dx, greaterThan(160));
      expect(
        tester.getCenter(find.byType(AdminNotificationBell)).dx,
        lessThan(160),
      );
      // No sync button: pulling Home down reads it again.
      expect(find.byTooltip('مزامنة'), findsNothing);
      await tester.fling(
        find.text('يحتاج قرارك'),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(queueReads(), 2);
      expect(repo.groceries, 0);
      await tester.tap(find.byTooltip('حسابي'));
      await tester.pumpAndSettle();
      // The account page, without the account's id.
      expect(find.text(AdminAccountStrings.title), findsOneWidget);
      expect(find.text('test-admin'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
