import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/localization/jovx_cart_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart' show JovxApiException;
import 'package:jovx_flutter_clean/features/cart/data/api_cart_repository.dart';
import 'package:jovx_flutter_clean/features/cart/domain/cart_repository.dart';
import 'package:jovx_flutter_clean/features/cart/presentation/add_to_cart_button.dart';
import 'package:jovx_flutter_clean/features/cart/presentation/cart_screen.dart';
import 'package:jovx_flutter_clean/features/notifications/services/notification_push_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

CartLine _line(String id, int quantity, {bool available = true}) => CartLine(
  productId: id,
  name: 'قميص $id',
  quantity: quantity,
  price: 1000,
  memberPrice: 900,
  imageUrl: '',
  outOfStock: false,
  available: available,
);

class _FakeCart implements CartRepository {
  _FakeCart([this.lines = const []]);

  List<CartLine> lines;
  Object? failure;
  final calls = <String>[];

  List<CartStore> get _stores => lines.isEmpty
      ? const []
      : [
          CartStore(
            storeId: 's1',
            storeName: 'متجر التجربة',
            expiresAt: DateTime.utc(2026, 12, 27, 9),
            lines: lines,
          ),
        ];

  @override
  Future<List<CartStore>> load() async => _stores;

  @override
  Future<List<CartStore>> setQuantity(String productId, int quantity) async {
    final error = failure;
    if (error != null) throw error;
    calls.add('set:$productId:$quantity');
    lines = [
      for (final line in lines)
        if (line.productId != productId) line,
      _line(productId, quantity),
    ];
    return _stores;
  }

  @override
  Future<List<CartStore>> remove(String productId) async {
    calls.add('remove:$productId');
    lines = [for (final line in lines) if (line.productId != productId) line];
    return _stores;
  }
}

Widget _app(Widget child) => MaterialApp(
  home: Directionality(textDirection: TextDirection.rtl, child: child),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the first add explains the cart, later ones only add', (tester) async {
    final cart = _FakeCart();
    // Centred: the app's messages show at the top and would cover a button there.
    await tester.pumpWidget(_app(Scaffold(body: Center(child: AddToCartButton(productId: 'p1', repository: cart)))));

    await tester.tap(find.byKey(const Key('product-add-to-cart')));
    await tester.pumpAndSettle();
    expect(find.text(JovxCartStrings.noticeBody), findsOneWidget);
    expect(cart.calls, isEmpty, reason: 'explained before anything is added');
    await tester.tap(find.byKey(const Key('cart-notice-ok')));
    await tester.pumpAndSettle();
    expect(cart.calls, ['set:p1:1']);

    await tester.tap(find.byKey(const Key('product-add-to-cart')));
    await tester.pumpAndSettle();
    expect(find.text(JovxCartStrings.noticeBody), findsNothing);
    expect(cart.calls, ['set:p1:1', 'set:p1:2']);
  });

  testWidgets('a refused add says why', (tester) async {
    SharedPreferences.setMockInitialValues({cartNoticeSeenKey: true});
    final cart = _FakeCart()..failure = JovxApiException('PRODUCT_NOT_AVAILABLE');
    await tester.pumpWidget(_app(Scaffold(body: AddToCartButton(productId: 'p1', repository: cart))));

    await tester.tap(find.byKey(const Key('product-add-to-cart')));
    await tester.pumpAndSettle();

    expect(find.text(JovxCartStrings.errors['PRODUCT_NOT_AVAILABLE']!), findsOneWidget);
  });

  testWidgets('the cart changes quantities and shows what is no longer offered', (tester) async {
    final cart = _FakeCart([_line('p1', 2), _line('old', 1, available: false)]);
    await tester.pumpWidget(_app(CartScreen(repository: cart, clock: () => DateTime.utc(2026, 12, 26, 10))));
    await tester.pumpAndSettle();

    expect(find.text(JovxCartStrings.hoursLeft(23)), findsOneWidget);
    expect(find.text(JovxCartStrings.unavailable), findsOneWidget);
    expect(find.byKey(const ValueKey('cart-plus-old')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('cart-minus-p1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cart-remove-old')));
    await tester.pumpAndSettle();
    expect(cart.calls, ['set:p1:1', 'remove:old']);
  });

  testWidgets('an open cart drops what was just sold when the push arrives', (tester) async {
    final cart = _FakeCart([_line('p1', 1)]);
    await tester.pumpWidget(_app(CartScreen(repository: cart, clock: () => DateTime.utc(2026, 12, 26, 10))));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cart-line-p1')), findsOneWidget);
    cart.lines = const [];
    JovxNotificationPushService.instance.incomingRevision.value++;
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cart-line-p1')), findsNothing);
  });

  test('the server\'s cart is read by store', () {
    final stores = storesFromCartView(
      const spring.CartView(
        stores: [
          spring.CartStoreView(
            storeId: 's1',
            storeName: ' متجر ',
            items: [spring.CartLineView(productId: 'p1', name: 'قميص', quantity: 2, memberPrice: 900, available: true)],
          ),
        ],
      ),
    );
    expect(stores.single.storeName, 'متجر');
    expect(stores.single.lines.single.quantity, 2);
    expect(stores.single.lines.single.available, isTrue);
  });
}
