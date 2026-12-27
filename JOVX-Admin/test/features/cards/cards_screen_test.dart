import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/features/cards/card_stock_providers.dart';
import 'package:jovx_admin_flutter/features/cards/cards_screen.dart';
import 'package:jovx_admin_flutter/features/cards/domain/card_stock.dart';

import '../../support/fake_card_stock.dart';

void main() {
  late FakeCardStock stock;

  setUp(() {
    stock = FakeCardStock(
      cards: [
        stockCard(),
        stockCard(
          id: 'sold',
          code: 'JOVX-000002',
          status: CardStatus.assigned,
          memberId: 'member-1',
        ),
        stockCard(
          id: 'stopped',
          code: 'JOVX-000003',
          status: CardStatus.suspended,
          batchLabel: 'دفعة 2',
        ),
      ],
    );
  });

  Future<void> show(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [cardStockRepositoryProvider.overrideWithValue(stock)],
        child: MaterialApp(
          theme: buildAdminTheme(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: child),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('reads the Spring stock of the scope: codes, batches, totals', (
    tester,
  ) async {
    await show(tester, const CardsScreen());
    expect(stock.reads, [(null, '')]);
    expect(find.text('JOVX-000001'), findsOneWidget);
    expect(find.text('JOVX-000002'), findsOneWidget);
    expect(find.text('الدفعة: دفعة 1'), findsNWidgets(2));
    expect(find.text('سُجّلت: 01/12/2026'), findsNWidgets(3));
    expect(find.text('بيعت: 08/12/2026'), findsNWidgets(2));
    expect(find.text('أوقفت: 20/12/2026'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'جاهزة (1)'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'مباعة (1)'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'موقوفة (1)'), findsOneWidget);
    // One-by-one status changes and deletion are not offered by the server.
    expect(find.byType(PopupMenuButton<String>), findsNothing);
    expect(find.text('حذف البطاقة'), findsNothing);
    expect(find.text('تعطيل البطاقة'), findsNothing);
    expect(find.textContaining('تُعرض أحدث البطاقات فقط'), findsNothing);
  });

  testWidgets('a chip asks the server for that status; search is sent on submit', (
    tester,
  ) async {
    await show(tester, CardsScreen(cards: stock));
    // The chips are one scrolling row.
    Future<void> choose(String label) async {
      final chip = find.widgetWithText(ChoiceChip, label);
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    await choose('موقوفة (1)');
    expect(stock.reads.last, (CardStatus.suspended, ''));
    expect(find.text('JOVX-000003'), findsOneWidget);
    expect(find.text('JOVX-000001'), findsNothing);

    await choose('الكل');
    await tester.enterText(find.byType(TextField), 'دفعة 2');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(stock.reads.last, (null, 'دفعة 2'));
    expect(find.text('JOVX-000003'), findsOneWidget);
    expect(find.text('JOVX-000002'), findsNothing);

    await tester.enterText(find.byType(TextField), 'لا شيء');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('لا توجد بطاقات ضمن هذه التصفية'), findsOneWidget);
  });

  testWidgets('says when the server holds more cards than the list shows', (
    tester,
  ) async {
    stock.countsAnswer = {CardStatus.inStock: 400};
    await show(tester, CardsScreen(cards: stock));
    expect(find.widgetWithText(ChoiceChip, 'جاهزة (400)'), findsOneWidget);
    expect(find.textContaining('تُعرض أحدث البطاقات فقط'), findsOneWidget);
  });

  testWidgets('registers a typed card under a batch and offers the batch again', (
    tester,
  ) async {
    await show(tester, CardsScreen(cards: stock));
    await tester.tap(find.text('إدخال رمز البطاقة يدويًا'));
    await tester.pumpAndSettle();
    final submit = find.widgetWithText(FilledButton, 'تسجيل البطاقة');
    await tester.enterText(
      find.byKey(const Key('card-entry-code')),
      ' 1234567890123 ',
    );
    await tester.pump();
    // The server needs a batch name: no registration without one.
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('card-entry-batch')), 'دفعة 3');
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(stock.registrations, [('دفعة 3', '1234567890123')]);
    expect(find.text('تم تسجيل البطاقة في المخزون.'), findsOneWidget);
    expect(find.text('1234567890123'), findsOneWidget);
    expect(stock.reads, hasLength(2));
    ScaffoldMessenger.of(tester.element(find.byType(CardsScreen))).clearSnackBars();
    await tester.pumpAndSettle();

    await tester.tap(find.text('إدخال رمز البطاقة يدويًا'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('card-entry-batch')))
          .controller!
          .text,
      'دفعة 3',
    );
    await tester.enterText(
      find.byKey(const Key('card-entry-code')),
      '1234567890123',
    );
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('البطاقة مسجّلة مسبقًا.'), findsOneWidget);
    expect(stock.reads, hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a refused code and a failed call are told apart', (tester) async {
    stock.invalidCodes.add('??');
    await show(tester, CardsScreen(cards: stock));
    Future<void> enter(String code) async {
      await tester.tap(find.text('إدخال رمز البطاقة يدويًا'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('card-entry-code')), code);
      await tester.enterText(find.byKey(const Key('card-entry-batch')), 'دفعة');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'تسجيل البطاقة'));
      await tester.pumpAndSettle();
    }

    await enter('??');
    expect(find.textContaining('رمز البطاقة غير صالح'), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.byType(CardsScreen))).clearSnackBars();
    await tester.pumpAndSettle();
    stock.registrationFailsWith = CardStockFailure.network;
    await enter('JOVX-000010');
    expect(find.textContaining('البطاقة نفسها لا تُضاف مرتين'), findsOneWidget);
    expect(stock.registrations, [('دفعة', '??')]);
  });

  testWidgets('read-only staff have no registration controls', (tester) async {
    await show(tester, CardsScreen(cards: stock, canWrite: false));
    expect(find.text('JOVX-000001'), findsOneWidget);
    expect(find.text('إضافة بطاقة بالمسح'), findsNothing);
    expect(find.text('إدخال رمز البطاقة يدويًا'), findsNothing);
    expect(stock.registrations, isEmpty);
  });

  testWidgets('a failed first read is not an empty stock; retry restores it', (
    tester,
  ) async {
    stock.failWith = CardStockFailure.forbidden;
    await show(tester, CardsScreen(cards: stock));
    expect(find.text('ليست لديك صلاحية إدارة البطاقات.'), findsOneWidget);
    expect(find.text('لا توجد بطاقات ضمن هذه التصفية'), findsNothing);
    expect(find.text('هذا القسم قيد التجهيز'), findsNothing);
    stock.failWith = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('JOVX-000001'), findsOneWidget);
  });

  testWidgets('a failed refresh keeps the cards and offers a retry', (
    tester,
  ) async {
    final key = GlobalKey<CardsScreenState>();
    await show(tester, CardsScreen(key: key, cards: stock));
    stock.failWith = CardStockFailure.network;
    await key.currentState!.load();
    await tester.pumpAndSettle();
    expect(find.text('JOVX-000001'), findsOneWidget);
    expect(find.textContaining('تعذر الاتصال بالخادم'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
  });
}
