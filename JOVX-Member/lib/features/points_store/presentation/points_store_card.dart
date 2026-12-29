import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_points_store_strings.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../store/presentation/jovx_product_card.dart';
import '../domain/points_store_repository.dart';
import 'points_store_widgets.dart';

const _gap = 12.0;
const _barHeight = 6.0;
const _buttonGap = 8.0;

double _labelHeight(TextScaler scaler) => (scaler.scale(11) * 1.4).ceilToDouble();

double _buttonHeight(TextScaler scaler) => math.max(40, (scaler.scale(14) * 1.3).ceilToDouble() + 16);

/// Two cards of the points store side by side, shaped like the Store's: the same card
/// widget, priced in points, with the member's progress towards each.
class PointsStoreRow extends StatelessWidget {
  const PointsStoreRow({
    super.key,
    required this.products,
    required this.balance,
    required this.canReserve,
    required this.reservingId,
    required this.onReserve,
    this.onOpen,
  });

  /// One or two products.
  final List<PointsStoreProduct> products;

  /// The member's points. Progress and the button show only to who can reserve.
  final int balance;
  final bool canReserve;
  final String? reservingId;
  final void Function(PointsStoreProduct product) onReserve;

  /// A tap on the card itself; with null a tap does nothing.
  final void Function(PointsStoreProduct product)? onOpen;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = JovxProductCard.widthFor(constraints.maxWidth);
      final scaler = MediaQuery.textScalerOf(context);
      final footer = canReserve
          ? _barHeight + 4 + _labelHeight(scaler) + _buttonGap + _buttonHeight(scaler)
          : 0.0;
      final lines = products.map((p) => JovxProductCard.nameLines(context, p.name, width)).reduce(math.max);
      final height = JovxProductCard.heightFor(width, scaler, nameLines: lines, footerHeight: footer).ceilToDouble();
      return Row(
        children: [
          for (final (index, product) in products.indexed) ...[
            if (index > 0) const SizedBox(width: _gap),
            SizedBox(
              width: width,
              height: height,
              child: _card(product, footer),
            ),
          ],
        ],
      );
    },
  );

  Widget _card(PointsStoreProduct product, double footer) {
    final enough = balance >= product.pointsPrice;
    final card = JovxProductCard(
      image: (context, fit, alignment) => product.imageUrl.isEmpty
          ? const PointsStorePlaceholder()
          : JovxCachedNetworkImage(
              url: product.imageUrl,
              fit: fit,
              alignment: alignment,
              cacheWidth: 480,
              optimizeSupabase: false,
              placeholderBuilder: () => const PointsStorePlaceholder(),
              errorBuilder: () => const PointsStorePlaceholder(),
            ),
      seller: product.pickupPlace,
      name: product.name,
      price: product.pointsPrice,
      priceText: JovxPointsStoreStrings.points(product.pointsPrice),
      footerHeight: footer,
      footer: canReserve ? _footer(product, enough) : const SizedBox.shrink(),
      onTap: onOpen == null ? null : () => onOpen!(product),
    );
    return KeyedSubtree(
      key: ValueKey('points-product-${product.id}'),
      child: canReserve && enough ? PointsStoreGlow(child: card) : card,
    );
  }

  Widget _footer(PointsStoreProduct product, bool enough) {
    final price = product.pointsPrice;
    final progress = price <= 0 ? 1.0 : (balance / price).clamp(0.0, 1.0);
    final reserving = reservingId == product.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProgressBar(key: ValueKey('points-progress-${product.id}'), value: progress, enough: enough),
        const SizedBox(height: 4),
        Text(
          enough
              ? JovxPointsStoreStrings.enoughPoints
              : JovxPointsStoreStrings.remaining(price - balance),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            height: 1.4,
            fontWeight: FontWeight.w700,
            color: enough ? JovxColors.emerald : JovxColors.gray,
          ),
        ),
        const Spacer(),
        FilledButton(
          key: const Key('points-product-reserve'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(40),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: reservingId != null || !enough ? null : () => onReserve(product),
          child: reserving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(JovxPointsStoreStrings.reserve),
        ),
      ],
    );
  }
}

/// How far the member's points are towards one product, full at most.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({super.key, required this.value, required this.enough});

  final double value;
  final bool enough;

  @override
  Widget build(BuildContext context) => Semantics(
    value: '${(value * 100).floor()}%',
    child: Container(
      height: _barHeight,
      alignment: AlignmentDirectional.centerStart,
      decoration: BoxDecoration(
        color: JovxColors.lightGray,
        borderRadius: BorderRadius.circular(JovxRadii.pill),
      ),
      child: FractionallySizedBox(
        widthFactor: value,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: enough ? JovxColors.emerald : JovxColors.warmAccent,
            borderRadius: BorderRadius.circular(JovxRadii.pill),
          ),
        ),
      ),
    ),
  );
}

/// A very soft breathing frame around a product the member's points already cover. It
/// stands still when the system asks for less motion.
class PointsStoreGlow extends StatefulWidget {
  const PointsStoreGlow({super.key, required this.child});

  final Widget child;

  @override
  State<PointsStoreGlow> createState() => _PointsStoreGlowState();
}

class _PointsStoreGlowState extends State<PointsStoreGlow> with SingleTickerProviderStateMixin {
  static const _faint = .2;
  static const _clear = .75;

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: FadeTransition(
            opacity: _pulse.drive(Tween(begin: _faint, end: _clear).chain(CurveTween(curve: Curves.easeInOut))),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(JovxRadii.lg),
                border: Border.all(color: JovxColors.emerald, width: 2),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
