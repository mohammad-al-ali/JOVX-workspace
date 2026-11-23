import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_admin_screen.dart';

Map<String, dynamic> snapshot() => {
  'store': {'active': true, 'accepts_orders': true},
  'rows': <dynamic>[],
  'active_rows': [
    {
      'id': 'order',
      'order_number': 'DHC-1',
      'status': 'placed',
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'estimated_total_syp': 10000,
      'items': [
        {
          'id': 'item',
          'status': 'reserved',
          'product_name_snapshot': 'خبز',
          'requested_quantity': 2,
        },
      ],
    },
  ],
};

class _Repository implements AdminRepository {
  int requests = 0;
  Completer<Map<String, dynamic>>? pending;
  AdminApiException? failure;
  @override
  Future<Map<String, dynamic>> groceryOrderOperations() async {
    requests++;
    if (failure != null) throw failure!;
    return pending?.future ?? snapshot();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected data fetch: ${invocation.memberName}');
}

class _Api extends AdminApi {
  final calls = <Map<String, dynamic>>[];
  @override
  Future<Map<String, dynamic>> function(
    String name, {
    String method = 'GET',
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
    bool retry401 = true,
  }) async {
    calls.add({'name': name, 'query': query});
    return {};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _showOrders(WidgetTester tester, _Repository repo) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: GroceryAdminScreen(repository: repo)),
    ),
  );
  await tester.pump();
}

void main() {
  test('repository requests only the compact order payloads', () async {
    final api = _Api();
    final repo = AdminRepository(api: api);
    await repo.groceryOrderOperations();
    await repo.orders();
    await repo.olderOrders(150);
    expect(api.calls[0]['query'], {'section': 'operations'});
    expect(api.calls[1]['query'], {'compact': '1'});
    expect(api.calls[2]['query'], {'offset': '150', 'compact': '1'});
  });
  testWidgets(
    'one request shows grocery orders without waiting for overview or catalog',
    (tester) async {
      final repo = _Repository()..pending = Completer<Map<String, dynamic>>();
      await _showOrders(tester, repo);
      expect(repo.requests, 1);
      repo.pending!.complete(snapshot());
      await tester.pumpAndSettle();
      expect(find.textContaining('DHC-1'), findsOneWidget);
      expect(find.text('تأكيد الطلب وإرسال للأرشفة'), findsOneWidget);
      expect(repo.requests, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('failed initial load shows retry instead of a false empty list', (
    tester,
  ) async {
    final repo = _Repository()
      ..failure = const AdminApiException('NETWORK_TIMEOUT');
    await _showOrders(tester, repo);
    await tester.pumpAndSettle();
    expect(find.textContaining('تعذر تحميل الطلبات'), findsOneWidget);
    expect(find.text('لا توجد طلبات بانتظار التجهيز'), findsNothing);
    repo.failure = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.textContaining('DHC-1'), findsOneWidget);
    expect(repo.requests, 2);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('polls do not overlap or load while another page covers orders', (
    tester,
  ) async {
    final repo = _Repository();
    await _showOrders(tester, repo);
    await tester.pumpAndSettle();
    repo.pending = Completer<Map<String, dynamic>>();
    await tester.pump(const Duration(seconds: 15));
    expect(repo.requests, 2);
    await tester.pump(const Duration(seconds: 15));
    expect(repo.requests, 2);
    repo.pending!.complete(snapshot());
    repo.pending = null;
    await tester.pumpAndSettle();
    final navigator = Navigator.of(
      tester.element(find.byType(GroceryAdminScreen)),
    );
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('details')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 16));
    expect(repo.requests, 2);
    navigator.pop();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();
    expect(repo.requests, 3);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'explicit refresh waits for older polling then fetches fresh data',
    (tester) async {
      final repo = _Repository();
      await _showOrders(tester, repo);
      await tester.pumpAndSettle();
      repo.pending = Completer<Map<String, dynamic>>();
      await tester.pump(const Duration(seconds: 15));
      expect(repo.requests, 2);
      await tester.tap(find.byTooltip('تحديث'));
      await tester.pump();
      expect(repo.requests, 2);
      repo.pending!.complete(snapshot());
      repo.pending = null;
      await tester.pumpAndSettle();
      expect(repo.requests, 3);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
