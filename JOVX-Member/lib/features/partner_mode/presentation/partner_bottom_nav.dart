import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_component_metrics.dart';
import '../../../core/design/jovx_motion.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';

/// The partner's bottom bar, in the language of the member's: a white bar with rounded
/// top corners, a mint pill under the selected tab and a raised round button in the
/// middle. Here the round button is the sale, the partner's most frequent action.
///
/// In a right-to-left screen the home and products tabs sit to the right of the
/// sale button, the wallet and the account to its left.
class PartnerBottomNav extends StatelessWidget {
  const PartnerBottomNav({super.key, required this.selectedIndex, required this.onSelected, required this.onSell});

  /// How far the sale button reaches above the white bar.
  static const overhang = 30.0;

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onSell;

  static List<_Item> get _items => <_Item>[
    _Item(JovxPartnerHomeStrings.tabHome, Icons.home_outlined, Icons.home_rounded),
    _Item(JovxPartnerHomeStrings.tabProducts, Icons.inventory_2_outlined, Icons.inventory_2_rounded),
    _Item(JovxPartnerHomeStrings.tabWallet, Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded),
    _Item(JovxPartnerHomeStrings.tabStore, Icons.storefront_outlined, Icons.storefront_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final inset = bottom > 0 ? bottom : 6.0;
    final barHeight = 6 + JovxComponentMetrics.navHeight + inset;

    Widget tab(int index) => Expanded(
      child: _Tab(item: _items[index], selected: index == selectedIndex, onTap: () => onSelected(index)),
    );

    return SizedBox(
      height: overhang + barHeight,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: barHeight,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                boxShadow: [BoxShadow(color: Color(0x160D1B16), blurRadius: 14, offset: Offset(0, -4))],
              ),
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: inset,
            height: JovxComponentMetrics.navHeight,
            child: Row(children: [tab(0), tab(1), const SizedBox(width: _SellButton.width), tab(2), tab(3)]),
          ),
          Positioned(
            top: 0,
            bottom: inset,
            left: 0,
            right: 0,
            child: Align(alignment: Alignment.topCenter, child: _SellButton(onTap: onSell)),
          ),
        ],
      ),
    );
  }
}

class _Item {
  const _Item(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _Tab extends StatelessWidget {
  const _Tab({required this.item, required this.selected, required this.onTap});
  final _Item item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: item.label,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: JovxMotionSpec.fast,
            curve: Curves.easeOutCubic,
            width: selected ? 42 : 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: selected ? JovxColors.mintSoft : Colors.transparent,
            ),
            child: Icon(
              selected ? item.selectedIcon : item.icon,
              size: selected ? JovxComponentMetrics.navSelectedIconSize : JovxComponentMetrics.navIconSize,
              color: selected ? JovxColors.evergreen : const Color(0xFF707070),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              item.label,
              maxLines: 1,
              style: JovxTypography.caption.copyWith(
                fontSize: JovxComponentMetrics.navLabelSize,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? JovxColors.evergreen : JovxColors.gray,
              ),
            ),
          ),
          const SizedBox(height: 3),
          AnimatedContainer(
            duration: JovxMotionSpec.fast,
            width: selected ? 28 : 0,
            height: 3,
            decoration: BoxDecoration(color: JovxColors.emerald, borderRadius: BorderRadius.circular(3)),
          ),
        ],
      ),
    ),
  );
}

class _SellButton extends StatefulWidget {
  const _SellButton({required this.onTap});
  static const width = 92.0;
  final VoidCallback onTap;

  @override
  State<_SellButton> createState() => _SellButtonState();
}

class _SellButtonState extends State<_SellButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: JovxPartnerHomeStrings.tabSell,
    excludeSemantics: true,
    onTap: widget.onTap,
    child: SizedBox(
      width: _SellButton.width,
      child: GestureDetector(
        key: const Key('partner-nav-sell'),
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) {
          setState(() => _pressed = false);
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        child: Column(
          children: [
            AnimatedScale(
              scale: _pressed ? .92 : 1,
              duration: JovxMotionSpec.fast,
              child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: JovxColors.evergreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: const [BoxShadow(color: Color(0x33092C27), blurRadius: 12, offset: Offset(0, 5))],
                ),
                child: const Icon(Icons.qr_code_scanner_rounded, color: JovxColors.brandGold, size: 28),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              JovxPartnerHomeStrings.tabSell,
              style: JovxTypography.caption.copyWith(
                fontSize: JovxComponentMetrics.navLabelSize,
                fontWeight: FontWeight.w700,
                color: JovxColors.evergreen,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
