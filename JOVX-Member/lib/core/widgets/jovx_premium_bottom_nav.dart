import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/jovx_colors.dart';
import '../design/jovx_component_metrics.dart';
import '../design/jovx_motion.dart';
import '../design/jovx_typography.dart';
import '../localization/jovx_shell_strings.dart';
import '../localization/jovx_l10n.dart';

/// The member shell's bar: four buttons around a raised card button.
///
/// In a right-to-left screen, home and partners sit to the right of the card
/// button, the store and "watch and earn" to its left. A tap on the card button
/// and a hold on it do different things; a ring fills while it is held.
///
/// "Watch and earn" is not a tab: it has no page and is never selected. A tap
/// calls [onWatchEarnTap] (the shell shows a "coming soon" notice) and nothing
/// else changes. Screen readers read it as a button, without the "selected"
/// state the real tabs carry.
class JovxPremiumBottomNav extends StatelessWidget {
  /// How far the card button's ring reaches above the white bar. The widget is
  /// this much taller than the bar, and that strip is transparent.
  static const overhang = 38.0;

  /// Position of the card page among the shell's pages.
  static const cardIndex = 3;

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// Tap on the card button. Without it the card page is selected.
  final VoidCallback? onCardTap;

  /// Held the card button until the ring closed. Without it the card page is
  /// selected.
  final VoidCallback? onCardHold;

  /// Tap on the "watch and earn" button, which opens no page.
  final VoidCallback onWatchEarnTap;

  const JovxPremiumBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.onWatchEarnTap,
    this.onCardTap,
    this.onCardHold,
  });

  static List<_NavItem> get _items => <_NavItem>[
    _NavItem(jovxL10n.navHome, Icons.home_outlined, Icons.home_rounded),
    _NavItem(jovxL10n.navPartners, Icons.handshake_outlined, Icons.handshake_rounded),
    _NavItem(jovxL10n.navStore, Icons.storefront_outlined, Icons.storefront_rounded),
    _NavItem(jovxL10n.navMyCard, Icons.qr_code_2_outlined, Icons.qr_code_2_rounded),
  ];

  static _NavItem get _watchEarn => _NavItem(
    JovxShellStrings.watchEarnLabel,
    Icons.ondemand_video_outlined,
    Icons.play_circle_fill_rounded,
  );

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final inset = bottom > 0 ? bottom : 6.0;
    final barHeight = 6 + JovxComponentMetrics.navHeight + inset;

    Widget tab(int index) => Expanded(
      child: _NavTab(
        item: _items[index],
        selected: index == selectedIndex,
        onTap: () => onSelected(index),
      ),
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
                boxShadow: [
                  BoxShadow(
                    color: Color(0x160D1B16),
                    blurRadius: 14,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: inset,
            height: JovxComponentMetrics.navHeight,
            child: Row(
              children: [
                tab(0),
                tab(1),
                const SizedBox(width: _CardButton.width),
                tab(2),
                Expanded(
                  child: _NavTab(
                    item: _watchEarn,
                    selected: false,
                    selectable: false,
                    onTap: onWatchEarnTap,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            bottom: inset,
            left: 0,
            right: 0,
            child: Align(
              alignment: Alignment.topCenter,
              child: _CardButton(
                label: _items[cardIndex].label,
                icon: _items[cardIndex].selectedIcon,
                selected: selectedIndex == cardIndex,
                onTap: onCardTap ?? () => onSelected(cardIndex),
                onHold: onCardHold ?? () => onSelected(cardIndex),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final _NavItem item;
  final bool selected;

  /// False for a button that is not a tab: it never carries the "selected"
  /// state, not even "not selected".
  final bool selectable;
  final VoidCallback onTap;

  const _NavTab({
    required this.item,
    required this.selected,
    required this.onTap,
    this.selectable = true,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selectable ? selected : null,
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
              size: selected
                  ? JovxComponentMetrics.navSelectedIconSize
                  : JovxComponentMetrics.navIconSize,
              color: selected ? JovxColors.evergreen : const Color(0xFF707070),
            ),
          ),
          const SizedBox(height: 2),
          // Narrow phones shrink a long label instead of cutting it.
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
            decoration: BoxDecoration(
              color: JovxColors.emerald,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ],
      ),
    ),
  );
}

class _CardButton extends StatefulWidget {
  static const width = 92.0;

  /// How long the button must be held. The ring takes this long to close.
  static const holdDuration = Duration(milliseconds: 600);

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap, onHold;

  const _CardButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.onHold,
  });

  @override
  State<_CardButton> createState() => _CardButtonState();
}

class _CardButtonState extends State<_CardButton>
    with SingleTickerProviderStateMixin {
  static const _ring = 92.0;
  static const _circle = 62.0;

  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: _CardButton.holdDuration,
    // "Reduce motion" must not shorten the hold, or every tap would count as
    // one.
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener(_onStatus);

  bool _pressed = false;
  bool _held = false;

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !_pressed) return;
    _held = true;
    HapticFeedback.lightImpact();
    widget.onHold();
  }

  void _down(TapDownDetails _) {
    setState(() => _pressed = true);
    _held = false;
    _hold.forward(from: 0);
  }

  void _release({required bool tapped}) {
    final wasHeld = _held;
    setState(() => _pressed = false);
    _held = false;
    _hold.reset();
    if (tapped && !wasHeld) widget.onTap();
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: widget.selected,
    label: widget.label,
    onTap: widget.onTap,
    onLongPress: widget.onHold,
    excludeSemantics: true,
    child: SizedBox(
      width: _CardButton.width,
      child: Column(
        mainAxisSize: MainAxisSize.max,
        children: [
          GestureDetector(
            key: const Key('nav-card-button'),
            behavior: HitTestBehavior.opaque,
            onTapDown: _down,
            onTapUp: (_) => _release(tapped: true),
            onTapCancel: () => _release(tapped: false),
            // The ring is wider than a fingertip so it stays visible.
            child: SizedBox.square(
              dimension: _ring,
              child: CustomPaint(
                foregroundPainter: _HoldRingPainter(_hold),
                child: Center(
                  child: AnimatedScale(
                    scale: _pressed ? .92 : 1,
                    duration: JovxMotionSpec.fast,
                    child: Container(
                      width: _circle,
                      height: _circle,
                      decoration: BoxDecoration(
                        color: JovxColors.evergreen,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.selected
                              ? const Color(0xFFE8C66B)
                              : Colors.white,
                          width: 4,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33063E2D),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        widget.icon,
                        size: 30,
                        color: const Color(0xFFF6DC8C),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      style: JovxTypography.caption.copyWith(
                        fontSize: JovxComponentMetrics.navLabelSize,
                        fontWeight: FontWeight.w700,
                        color: JovxColors.evergreen,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A ring that closes clockwise from the top while the button is held.
class _HoldRingPainter extends CustomPainter {
  final Animation<double> progress;
  _HoldRingPainter(this.progress) : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress.value <= 0) return;
    const stroke = 5.0;
    final rect = (Offset.zero & size).deflate(stroke / 2 + 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x40E8C66B);
    canvas.drawArc(rect, 0, math.pi * 2, false, paint);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.value,
      false,
      paint..color = const Color(0xFFD9A93A),
    );
  }

  @override
  bool shouldRepaint(_HoldRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _NavItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _NavItem(this.label, this.icon, this.selectedIcon);
}
