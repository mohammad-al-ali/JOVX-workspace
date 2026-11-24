import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/core/storage/admin_session_store.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_receipt_store.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_receive_dialog.dart';

class TestSession extends AdminSessionStore {
  @override
  Future<AdminSession?> read() async => const AdminSession(
    accessToken: 'test-token',
    refreshToken: 'test-refresh',
    expiresAt: null,
    tokenType: 'bearer',
  );
}

class MemoryReceiptStore extends GroceryReceiptStore {
  MemoryReceiptStore() : super(TestSession());
  Map<String, dynamic>? value;
  bool failWrite = false;
  @override
  Future<Map<String, dynamic>?> read() async => value;
  @override
  Future<void> write(Map<String, dynamic> data) async {
    if (failWrite) throw StateError('storage unavailable');
    value = Map.of(data);
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

Future<void> open(
  WidgetTester tester,
  MemoryReceiptStore store,
  Future<http.Response> Function(http.Request) handler,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<bool>(
              context: context,
              barrierDismissible: false,
              builder: (_) => GroceryReceiveDialog(
                repository: AdminRepository(
                  api: AdminApi(
                    sessions: TestSession(),
                    client: MockClient(handler),
                  ),
                ),
                receiptStore: store,
                products: const [
                  {
                    'id': 'product-1',
                    'name_ar': 'بندورة',
                    'track_expiry': true,
                  },
                ],
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> fill(WidgetTester tester) async {
  await tester.enterText(find.byKey(const ValueKey('receipt_quantity')), '٢٫٥');
  await tester.enterText(find.byKey(const ValueKey('receipt_cost')), '١٠');
  await tester.enterText(
    find.byKey(const ValueKey('receipt_expiry')),
    '2099-01-01',
  );
}

void main() {
  testWidgets(
    'pending blocks double submit; preserves payload on timeout and reopens with same key',
    (tester) async {
      final store = MemoryReceiptStore();
      final hold = Completer<http.Response>();
      final requests = <Map<String, dynamic>>[];
      Future<http.Response> handler(http.Request req) async {
        final body = Map<String, dynamic>.from(jsonDecode(req.body) as Map);
        requests.add(body);
        expect(store.value, isNotNull);
        return requests.length == 1
            ? hold.future
            : http.Response('{"ok":true}', 200);
      }

      await open(tester, store, handler);
      await fill(tester);
      await tester.tap(find.text('استلام'));
      await tester.pump();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(requests.length, 1);
      hold.completeError(TimeoutException('test'));
      await tester.pumpAndSettle();
      expect(find.byType(GroceryReceiveDialog), findsOneWidget);
      final key = store.value!['request_key'];
      await tester.tap(find.text('إغلاق'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('إعادة التحقق'), findsOneWidget);
      await tester.tap(find.text('إعادة التحقق'));
      await tester.pumpAndSettle();
      expect(requests.last['request_key'], key);
      expect(requests.last['quantity'], 2.5);
      expect(store.value, isNull);
      expect(find.byType(GroceryReceiveDialog), findsNothing);
    },
  );
  testWidgets('required expiry validated without closing or request', (
    tester,
  ) async {
    var calls = 0;
    await open(tester, MemoryReceiptStore(), (_) async {
      calls++;
      return http.Response('{}', 200);
    });
    await tester.enterText(find.byKey(const ValueKey('receipt_cost')), '10');
    await tester.tap(find.text('استلام'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.text('تاريخ الصلاحية مطلوب لهذا المنتج.'), findsOneWidget);
  });
  testWidgets('definitive rejection keeps inputs and allows correction', (
    tester,
  ) async {
    final store = MemoryReceiptStore();
    await open(
      tester,
      store,
      (_) async => http.Response(
        '{"error":"RECEIPT_REJECTED","reason":"EXPIRY_PAST"}',
        400,
      ),
    );
    await fill(tester);
    await tester.tap(find.text('استلام'));
    await tester.pumpAndSettle();
    expect(store.value, isNull);
    expect(find.text('٢٫٥'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('receipt_quantity')))
          .enabled,
      isTrue,
    );
  });
  testWidgets('storage failure never sends a stock request', (tester) async {
    var calls = 0;
    final store = MemoryReceiptStore()..failWrite = true;
    await open(tester, store, (_) async {
      calls++;
      return http.Response('{}', 200);
    });
    await fill(tester);
    await tester.tap(find.text('استلام'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.byType(GroceryReceiveDialog), findsOneWidget);
  });
}
