import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_cart_strings.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../notifications/presentation/refresh_after_push.dart';
import '../data/api_cart_repository.dart';
import '../domain/cart_repository.dart';
import 'cart_controller.dart';

void openCart(BuildContext context, {CartRepository repository = const ApiCartRepository()}) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CartScreen(repository: repository)));
}

/// The member's cart, by store.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key, this.repository = const ApiCartRepository(), this.clock});

  final CartRepository repository;
  final DateTime Function()? clock;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> with RefreshAfterPush {
  late final CartController _cart = CartController(repository: widget.repository)..load();

  /// A sale at the counter empties the store's part of the cart.
  @override
  void refreshAfterPush() => _cart.load();

  @override
  void dispose() {
    _cart.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: jovxTextDirection,
    child: Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(title: JovxCartStrings.title),
      body: ListenableBuilder(listenable: _cart, builder: (context, _) => _body()),
    ),
  );

  Widget _body() {
    final stores = _cart.stores;
    if (stores == null) {
      return Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: _cart.error != null
            ? JovxErrorState(message: _cart.error!, onRetry: _cart.load)
            : const JovxSkeletonBar(height: 140, radius: 18),
      );
    }
    return RefreshIndicator(
      onRefresh: _cart.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(JovxSpacing.md),
        children: [
          if (_cart.error != null)
            Text(_cart.error!, key: const Key('cart-error'), style: const TextStyle(color: JovxColors.error)),
          Text(
            stores.isEmpty ? JovxCartStrings.empty : JovxCartStrings.intro,
            style: JovxTypography.body.copyWith(color: JovxColors.gray),
          ),
          for (final store in stores) ...[
            const SizedBox(height: JovxSpacing.md),
            _StoreHeading(store: store, now: (widget.clock ?? DateTime.now)()),
            for (final line in store.lines) _CartTile(line: line, cart: _cart),
          ],
        ],
      ),
    );
  }
}

class _StoreHeading extends StatelessWidget {
  const _StoreHeading({required this.store, required this.now});
  final CartStore store;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final left = store.expiresAt?.difference(now);
    return Padding(
      padding: const EdgeInsets.only(bottom: JovxSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(store.storeName, style: JovxTypography.h3),
          if (left != null)
            Text(
              left.inHours >= 1 ? JovxCartStrings.hoursLeft(left.inHours) : JovxCartStrings.lessThanHour,
              style: JovxTypography.caption.copyWith(color: JovxColors.gray),
            ),
        ],
      ),
    );
  }
}

class _CartTile extends StatelessWidget {
  const _CartTile({required this.line, required this.cart});
  final CartLine line;
  final CartController cart;

  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey('cart-line-${line.productId}'),
    margin: const EdgeInsets.only(bottom: JovxSpacing.xs),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: line.available ? Colors.white : JovxColors.lightGray,
      borderRadius: BorderRadius.circular(JovxRadii.md),
      border: Border.all(color: JovxColors.lightGray),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(line.name, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700)),
              if (line.available)
                Text(
                  '${JovxCurrency.format(line.memberPrice)} ${JovxPartnerHomeStrings.currencyUnit}',
                  style: JovxTypography.caption.copyWith(color: JovxColors.evergreen),
                )
              else
                Text(JovxCartStrings.unavailable, style: JovxTypography.caption.copyWith(color: JovxColors.error)),
              if (line.available && line.outOfStock)
                Text(JovxCartStrings.outOfStock, style: JovxTypography.caption.copyWith(color: JovxColors.error)),
            ],
          ),
        ),
        if (line.available) ...[
          IconButton(
            key: ValueKey('cart-minus-${line.productId}'),
            tooltip: JovxCartStrings.decrease,
            onPressed: cart.busy || line.quantity <= 1 ? null : () => cart.setQuantity(line, line.quantity - 1),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('${line.quantity}', style: const TextStyle(fontWeight: FontWeight.w800)),
          IconButton(
            key: ValueKey('cart-plus-${line.productId}'),
            tooltip: JovxCartStrings.increase,
            onPressed: cart.busy ? null : () => cart.setQuantity(line, line.quantity + 1),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
        IconButton(
          key: ValueKey('cart-remove-${line.productId}'),
          tooltip: JovxCartStrings.remove,
          onPressed: cart.busy ? null : () => cart.remove(line),
          icon: const Icon(Icons.delete_outline),
        ),
      ],
    ),
  );
}
