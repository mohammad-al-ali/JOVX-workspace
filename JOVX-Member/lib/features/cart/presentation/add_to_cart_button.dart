import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_component_metrics.dart';
import '../../../core/localization/jovx_cart_strings.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../domain/cart_repository.dart';
import 'cart_controller.dart';
import 'cart_screen.dart';

/// Where the app remembers that the cart was explained on this phone.
const cartNoticeSeenKey = 'jovx_cart_notice_seen';

/// «أضف للسلة» on the product page. The first time on a phone it explains what the cart is
/// before adding anything (owner decision 2026-12-26).
class AddToCartButton extends StatefulWidget {
  const AddToCartButton({super.key, required this.productId, required this.repository});

  final String productId;
  final CartRepository repository;

  @override
  State<AddToCartButton> createState() => _AddToCartButtonState();
}

class _AddToCartButtonState extends State<AddToCartButton> {
  bool _busy = false;

  Future<void> _explainOnce() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(cartNoticeSeenKey) ?? false) return;
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: jovxTextDirection,
        child: AlertDialog(
          title: Text(JovxCartStrings.noticeTitle),
          content: Text(JovxCartStrings.noticeBody),
          actions: [
            FilledButton(
              key: const Key('cart-notice-ok'),
              onPressed: () => Navigator.pop(ctx),
              child: Text(JovxCartStrings.noticeOk),
            ),
          ],
        ),
      ),
    );
    await preferences.setBool(cartNoticeSeenKey, true);
  }

  Future<void> _add() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _explainOnce();
      final quantity = await addOneToCart(widget.repository, widget.productId);
      if (mounted) showJovxSnack(context, JovxCartStrings.added(quantity));
    } catch (error) {
      if (mounted) showJovxSnack(context, cartErrorText(error));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: FilledButton.icon(
          key: const Key('product-add-to-cart'),
          onPressed: _busy ? null : _add,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(JovxComponentMetrics.buttonHeight),
            backgroundColor: JovxColors.evergreen,
          ),
          icon: const Icon(Icons.add_shopping_cart),
          label: Text(_busy ? JovxCartStrings.adding : JovxCartStrings.add),
        ),
      ),
      IconButton(
        key: const Key('product-view-cart'),
        tooltip: JovxCartStrings.view,
        onPressed: () => openCart(context, repository: widget.repository),
        icon: const Icon(Icons.shopping_cart_outlined, color: JovxColors.evergreen),
      ),
    ],
  );
}
