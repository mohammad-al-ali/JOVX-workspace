import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_offer_card.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the value, the titled groups and the hint', (
    tester,
  ) async {
    await _pump(
      tester,
      const PartnerOfferCard(
        value: '15%',
        title: 'خصم 15% على الفاتورة',
        subtitle: 'خصم على الفاتورة لأعضاء JOVX',
        conditions: [
          PartnerOfferFact('الحد الأدنى للفاتورة', '50,000 ل.س'),
          PartnerOfferFact('الاستخدام', 'مرة لكل عضو'),
        ],
        period: [PartnerOfferFact('متاح حتى', '2027/01/31', ltr: true)],
        terms: 'يشمل جميع المنتجات عدا العروض.',
        showFirstSavingHint: true,
      ),
    );

    expect(find.text('15%'), findsOneWidget);
    expect(find.text('خصم 15% على الفاتورة'), findsOneWidget);
    expect(find.text('الشروط'), findsOneWidget);
    expect(find.text('50,000 ل.س'), findsOneWidget);
    expect(find.text('المدة'), findsOneWidget);
    expect(find.text('2027/01/31'), findsOneWidget);
    expect(find.text('ما يشمله الخصم'), findsOneWidget);
    expect(find.text('يشمل جميع المنتجات عدا العروض.'), findsOneWidget);
    expect(
      find.text('قدّم عضويتك عند الدفع وابدأ أول توفيرك هنا.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaves out the groups that have nothing to show', (
    tester,
  ) async {
    await _pump(
      tester,
      const PartnerOfferCard(value: 'ميزة', title: 'خصم العضوية'),
    );

    expect(find.text('ميزة'), findsOneWidget);
    expect(find.text('الشروط'), findsNothing);
    expect(find.text('المدة'), findsNothing);
    expect(find.text('ما يشمله الخصم'), findsNothing);
    expect(
      find.text('قدّم عضويتك عند الدفع وابدأ أول توفيرك هنا.'),
      findsNothing,
    );
  });

  testWidgets('the notes card shows what the discounts cover', (tester) async {
    await _pump(
      tester,
      const PartnerOfferNotes(terms: 'لا يشمل التوصيل.'),
    );

    expect(find.text('ما يشمله الخصم'), findsOneWidget);
    expect(find.text('لا يشمل التوصيل.'), findsOneWidget);
    expect(
      find.text('قدّم عضويتك عند الدفع وابدأ أول توفيرك هنا.'),
      findsNothing,
    );
  });
}
