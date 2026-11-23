import 'package:flutter/material.dart';
import '../design/jovx_colors.dart';
import '../design/jovx_component_metrics.dart';
import '../design/jovx_motion.dart';
import '../design/jovx_typography.dart';

class JovxPremiumBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const JovxPremiumBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  static const _items = <_NavItem>[
    _NavItem('الرئيسية', Icons.home_outlined, Icons.home_rounded),
    _NavItem('الشركاء', Icons.handshake_outlined, Icons.handshake_rounded),
    _NavItem('المتجر', Icons.storefront_outlined, Icons.storefront_rounded),
    _NavItem('بطاقتي', Icons.qr_code_2_outlined, Icons.qr_code_2_rounded),
    _NavItem('شاهد واربح', Icons.ondemand_video_outlined, Icons.play_circle_fill_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Color(0x160D1B16),
            blurRadius: 14,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(8, 6, 8, bottom > 0 ? bottom : 6),
        child: SizedBox(
          height: JovxComponentMetrics.navHeight,
          child: Row(
            children: List.generate(_items.length, (index) {
              final item = _items[index];
              final selected = index == selectedIndex;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: selected,
                  label: item.label,
                  child: InkWell(
                    onTap: () => onSelected(index),
                    borderRadius: BorderRadius.circular(22),
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    child: AnimatedContainer(
                      duration: JovxMotionSpec.fast,
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.center,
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
                              color: selected
                                  ? JovxColors.mintSoft
                                  : Colors.transparent,
                            ),
                            child: Icon(
                              selected ? item.selectedIcon : item.icon,
                              size: selected
                                  ? JovxComponentMetrics.navSelectedIconSize
                                  : JovxComponentMetrics.navIconSize,
                              color: selected
                                  ? JovxColors.evergreen
                                  : const Color(0xFF707070),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.label,
                            maxLines: 1,
                            style: JovxTypography.caption.copyWith(
                              fontSize: JovxComponentMetrics.navLabelSize,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                              color: selected ? JovxColors.evergreen : JovxColors.gray,
                            ),
                          ),
                          const SizedBox(height: 3),
                          AnimatedContainer(
                            duration: JovxMotionSpec.fast,
                            width: selected ? 28 : 0,
                            height: 3,
                            decoration: BoxDecoration(
                              color: JovxColors.emerald,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _NavItem(this.label, this.icon, this.selectedIcon);
}
