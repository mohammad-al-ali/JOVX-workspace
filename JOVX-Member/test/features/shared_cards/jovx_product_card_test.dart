import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/store/presentation/jovx_product_card.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_widgets.dart'
    show storeMoney;

Widget _image(BuildContext context, BoxFit fit, AlignmentGeometry alignment) =>
    const ColoredBox(color: Colors.grey);

Future<void> _pump(
  WidgetTester tester,
  JovxProductCard card, {
  double width = 165,
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: Builder(
                builder: (context) => SizedBox(
                  width: width,
                  height: JovxProductCard.heightFor(
                    width,
                    MediaQuery.textScalerOf(context),
                  ),
                  child: card,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows seller, name, prices, discount and points', (
    tester,
  ) async {
    var opened = 0;
    await _pump(
      tester,
      JovxProductCard(
        image: _image,
        seller: 'مطعم الشام',
        name: 'شاورما دجاج عائلية',
        price: 38000,
        oldPrice: 45000,
        discountPercent: 15,
        points: 380,
        featured: true,
        onTap: () => opened++,
      ),
    );

    expect(find.text('مطعم الشام'), findsOneWidget);
    expect(find.text('شاورما دجاج عائلية'), findsOneWidget);
    expect(find.text(storeMoney(38000)), findsOneWidget);
    expect(find.text(storeMoney(45000)), findsOneWidget);
    expect(find.text('15%'), findsOneWidget);
    expect(find.text('380 نقطة'), findsOneWidget);
    expect(find.text('مميز'), findsOneWidget);
    expect(find.byKey(const Key('product-card-favorite')), findsNothing);

    await tester.tap(find.text('شاورما دجاج عائلية'));
    expect(opened, 1);
  });

  testWidgets('no old price, points or discount when there are none', (
    tester,
  ) async {
    await _pump(
      tester,
      const JovxProductCard(
        image: _image,
        seller: 'متجر',
        name: 'منتج',
        price: 1000,
        oldPrice: 1000,
      ),
    );
    expect(find.text(storeMoney(1000)), findsOneWidget);
    expect(find.textContaining('نقطة'), findsNothing);
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('out of stock, views and the heart', (tester) async {
    var opened = 0, hearted = 0;
    await _pump(
      tester,
      JovxProductCard(
        image: _image,
        seller: 'متجر',
        name: 'منتج',
        price: 1000,
        outOfStock: true,
        views: 12,
        favorite: false,
        onFavoriteTap: () => hearted++,
        onTap: () => opened++,
      ),
    );
    expect(find.text('نفد حاليًا'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.bySemanticsLabel('إضافة للمفضلة'), findsOneWidget);

    await tester.tap(find.byKey(const Key('product-card-favorite')));
    expect(hearted, 1);
    expect(opened, 0);
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    for (final width in [154.0, 165.0]) {
      testWidgets('fits heightFor at width $width and text x$scale', (
        tester,
      ) async {
        await _pump(
          tester,
          JovxProductCard(
            image: _image,
            seller: 'صيدلية الحياة الكبرى في وسط المدينة',
            name: 'فيتامين سي 1000 ملغ عبوة كبيرة من ستين قرصاً فوارًا',
            price: 1540000,
            oldPrice: 2000000,
            discountPercent: 23,
            points: 15400,
            featured: true,
            views: 1234,
            favorite: true,
            onFavoriteTap: () {},
            onTap: () {},
          ),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
