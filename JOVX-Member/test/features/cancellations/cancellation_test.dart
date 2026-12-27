import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/localization/jovx_cancellation_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart' show JovxApiException;
import 'package:jovx_flutter_clean/features/cancellations/data/api_cancellation_repository.dart';
import 'package:jovx_flutter_clean/features/cancellations/domain/cancellation_repository.dart';
import 'package:jovx_flutter_clean/features/cancellations/presentation/cancellation_controller.dart';
import 'package:jovx_flutter_clean/features/cancellations/presentation/cancellation_requests_section.dart';

PendingCancellation _request(String id) => PendingCancellation(
  id: id,
  storeName: 'متجر التجربة',
  sellerName: 'البائع',
  buyerName: '',
  reason: 'خطأ في الكمية',
  soldAt: DateTime.utc(2026, 12, 27, 9),
  expiresAt: DateTime.now().add(const Duration(hours: 23, minutes: 30)),
  netAmount: 117000,
  discountAmount: 13000,
  points: 2600,
  lines: const [CancelledLine(name: 'بيتزا', quantity: 2, net: 108000)],
);

class _FakeRepository implements CancellationRepository {
  _FakeRepository(this.items);

  List<PendingCancellation> items;
  Object? failure;
  final calls = <String>[];

  @override
  Future<List<PendingCancellation>> pending() async => items;

  @override
  Future<void> accept(String cancellationId) => _answer('accept', cancellationId);

  @override
  Future<void> reject(String cancellationId) => _answer('reject', cancellationId);

  Future<void> _answer(String answer, String id) async {
    calls.add('$answer:$id');
    final error = failure;
    items = [for (final item in items) if (item.id != id) item];
    if (error != null) throw error;
  }
}

Future<(CancellationController, List<String>)> _pump(WidgetTester tester, _FakeRepository repository) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = CancellationController(repository: repository);
  addTearDown(controller.dispose);
  final answered = <String>[];
  await controller.load();
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: ListView(
            children: [
              CancellationRequestsSection(controller: controller, onAnswered: () => answered.add('answered')),
            ],
          ),
        ),
      ),
    ),
  );
  return (controller, answered);
}

/// Taps the card's button and then the same words in the confirmation dialog.
Future<void> _answer(WidgetTester tester, String button, String confirm) async {
  await tester.tap(find.byKey(Key(button)));
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text(confirm)));
  await tester.pumpAndSettle();
  // The confirmation message takes itself off the screen.
  await tester.pump(const Duration(seconds: 10));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the sale and sends the acceptance', (tester) async {
    final repository = _FakeRepository([_request('c1')]);
    final (_, answered) = await _pump(tester, repository);

    expect(find.text('متجر التجربة'), findsOneWidget);
    expect(find.text('خطأ في الكمية'), findsOneWidget);

    await _answer(tester, 'cancellation-accept-c1', JovxCancellationStrings.accept);

    expect(repository.calls, ['accept:c1']);
    expect(answered, ['answered']);
    expect(find.text(JovxCancellationStrings.title), findsNothing);
  });

  testWidgets('sends the refusal', (tester) async {
    final repository = _FakeRepository([_request('c1')]);
    await _pump(tester, repository);

    await _answer(tester, 'cancellation-reject-c1', JovxCancellationStrings.reject);

    expect(repository.calls, ['reject:c1']);
  });

  testWidgets('a request that ran out says so and leaves the list', (tester) async {
    final repository = _FakeRepository([_request('c1')])
      ..failure = JovxApiException('CANCEL_REQUEST_EXPIRED', status: 409);
    final (_, answered) = await _pump(tester, repository);

    await _answer(tester, 'cancellation-accept-c1', JovxCancellationStrings.accept);

    expect(find.text(JovxCancellationStrings.errors['CANCEL_REQUEST_EXPIRED']!), findsOneWidget);
    expect(find.text(JovxCancellationStrings.title), findsNothing);
    expect(answered, isEmpty);
  });

  test('a sale without a request cannot be answered and is left out', () {
    final sales = [
      spring.SaleView.fromJson({'id': 's1'}),
      spring.SaleView.fromJson({
        'id': 's2',
        'storeName': 'متجر',
        'netAmount': 900,
        'cancellation': {'id': 'c2', 'reason': 'خطأ'},
      }),
    ];

    final pending = pendingCancellationsFrom(sales);

    expect(pending.single.id, 'c2');
    expect(pending.single.netAmount, 900);
  });
}
