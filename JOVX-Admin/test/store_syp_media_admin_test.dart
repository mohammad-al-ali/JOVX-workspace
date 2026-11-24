import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/store/store_product_review_screen.dart';
import 'package:jovx_admin_flutter/features/store/store_syp.dart';

void main() {
  group('Admin Store whole-SYP and media contract', () {
    test('Store prices round-trip without legacy currency scaling', () {
      expect(storeMoneyInput(240000), '240000');
      expect(parseStoreMoney(storeMoneyInput(240000)), 240000);
      expect(storeMoneyInput(204000), '204000');
      expect(parseStoreMoney(storeMoneyInput(204000)), 204000);
      expect(storeMoney(36000), '36,000 ل.س');
    });

    test('empty primary fields fall back to the first image row', () {
      const url =
          'https://mxtyrcxofcswcrfcjvaf.supabase.co/storage/v1/object/public/store-products/farhan-mixed-nuts-1kg.png';
      expect(
        storeImageUrl({
          'primary_thumb': '',
          'primary_image': '',
          'images': [
            {
              'image_url': url,
              'thumb_url': '',
              'is_primary': true,
              'sort_order': 0,
            },
          ],
        }),
        url,
      );
    });

    testWidgets('partner product opens as read-only with all prices',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: StoreProductReviewScreen(
            product: {
              'name': 'مكسرات مشكلة – 1 كغ',
              'seller_name': 'محمصة فرحان',
              'seller_type': 'partner',
              'category': 'مكسرات',
              'list_price_syp': 240000,
              'member_price_syp': 204000,
              'stock_qty': 9999,
              'fulfillment': 'both',
              'status': 'published',
              'review_state': 'approved',
              'images': const [],
            },
          ),
        ),
      );

      expect(find.text('240,000 ل.س'), findsOneWidget);
      expect(find.text('204,000 ل.س'), findsOneWidget);
      expect(find.text('36,000 ل.س'), findsOneWidget);
      expect(find.text('عرض مراجعة فقط'), findsOneWidget);
    });
  });
}
