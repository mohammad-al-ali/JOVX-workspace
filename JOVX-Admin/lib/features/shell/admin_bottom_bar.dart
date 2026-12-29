import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../core/focus/admin_focus.dart';
import '../../core/theme/admin_tokens.dart';
import 'admin_quick_actions.dart';
import 'admin_shell_strings.dart';

const _quick = Duration(milliseconds: 150);

class AdminBarTab {
  const AdminBarTab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.highlighted = false,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool highlighted;
}

/// The staff bar, in the language of the member and partner apps: a white bar
/// with rounded top corners and a raised «+» in the middle.
///
/// A tap on «+» creates what the open tab is about (a membership sale unless
/// [tapId] says otherwise). Holding it until the ring closes opens the
/// other actions in an arc: the finger slides to one and lets go on it.
class AdminBottomBar extends StatelessWidget {
  const AdminBottomBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    this.actions = const [],
    this.tapId = 'sale',
    this.tapLabel,
  });

  /// How far the «+» ring reaches above the white bar.
  static const overhang = 38.0;

  final List<AdminBarTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// Empty for an account that cannot create anything: no «+» then.
  final List<AdminQuickAction> actions;

  /// The action a tap runs on the open tab, and what is written under «+»
  /// for it; the action's own label when null.
  final String tapId;
  final String? tapLabel;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final inset = bottom > 0 ? bottom : 6.0;
    final navHeight = 42 + MediaQuery.textScalerOf(context).scale(12) * 2;
    final barHeight = 6 + navHeight + inset;
    final hasAdd = actions.isNotEmpty;
    final lift = hasAdd ? overhang : 0.0;
    final before = hasAdd ? (tabs.length + 1) ~/ 2 : tabs.length;

    Widget tab(int index) => Expanded(
      child: _BarTab(
        tab: tabs[index],
        selected: index == selectedIndex,
        onTap: () => onSelected(index),
      ),
    );

    return SizedBox(
      height: lift + barHeight,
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
            left: 6,
            right: 6,
            bottom: inset,
            height: navHeight,
            // Each side of the «+» takes half, so it stays in the middle
            // when the tabs do not split evenly.
            child: hasAdd
                ? Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [for (var i = 0; i < before; i++) tab(i)],
                        ),
                      ),
                      const SizedBox(width: _AddButton.width),
                      Expanded(
                        child: Row(
                          children: [
                            for (var i = before; i < tabs.length; i++) tab(i),
                          ],
                        ),
                      ),
                    ],
                  )
                : Row(children: [for (var i = 0; i < before; i++) tab(i)]),
          ),
          if (hasAdd)
            Positioned(
              top: 0,
              bottom: inset,
              left: 0,
              right: 0,
              child: Align(
                alignment: Alignment.topCenter,
                child: _AddButton(
                  actions: actions,
                  tapId: tapId,
                  tapLabel: tapLabel,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BarTab extends StatelessWidget {
  const _BarTab({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final AdminBarTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colour = selected ? AdminPalette.forest : AdminPalette.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: _quick,
              width: selected ? 46 : 40,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: selected ? AdminPalette.greenSoft : Colors.transparent,
              ),
              child: AdminFocusGlow(
                enabled: tab.highlighted,
                child: Icon(
                  selected ? tab.selectedIcon : tab.icon,
                  size: 23,
                  color: colour,
                ),
              ),
            ),
            const SizedBox(height: 2),
            // Narrow phones shrink a long label instead of cutting it.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                tab.label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: colour,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatefulWidget {
  const _AddButton({
    required this.actions,
    required this.tapId,
    this.tapLabel,
  });

  final String tapId;
  final String? tapLabel;

  static const width = 88.0;

  /// How long the button must be held. The ring takes this long to close.
  static const holdDuration = Duration(milliseconds: 500);

  final List<AdminQuickAction> actions;

  @override
  State<_AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<_AddButton> with TickerProviderStateMixin {
  static const _ring = 88.0;
  static const _disc = 62.0;

  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: _AddButton.holdDuration,
    // "Reduce motion" must not shorten the hold, or every tap would count.
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener(_onStatus);
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  final _discKey = GlobalKey();
  final _hovered = ValueNotifier<int?>(null);
  OverlayEntry? _menu;
  List<Offset> _centres = const [];
  int? _pointer;
  bool _pressed = false;

  /// The tap's own action, when the account may do it.
  AdminQuickAction? get _tapped => widget.actions
      .where((action) => action.id == widget.tapId)
      .firstOrNull;

  /// What holding offers: everything the tap does not already do.
  List<AdminQuickAction> get _choices =>
      widget.actions.where((action) => action.id != widget.tapId).toList();

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _pointer == null) return;
    HapticFeedback.lightImpact();
    final box = _discKey.currentContext!.findRenderObject()! as RenderBox;
    final anchor = box.localToGlobal(box.size.center(Offset.zero));
    final choices = _choices;
    _centres = adminQuickActionCentres(
      choices.length,
      anchor: anchor,
      width: MediaQuery.sizeOf(context).width,
    );
    _hovered.value = null;
    final menu = OverlayEntry(
      builder: (_) => AdminQuickActionArc(
        actions: choices,
        anchor: anchor,
        centres: _centres,
        hovered: _hovered,
        animation: _open,
      ),
    );
    _menu = menu;
    Overlay.of(context, rootOverlay: true).insert(menu);
    _open.forward(from: 0);
  }

  void _down(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    setState(() => _pressed = true);
    if (_choices.isNotEmpty) _hold.forward(from: 0);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer || _menu == null) return;
    final over = adminQuickActionAt(event.position, _centres);
    if (over == _hovered.value) return;
    if (over != null) HapticFeedback.selectionClick();
    _hovered.value = over;
  }

  void _up(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    if (_menu != null) {
      final over = adminQuickActionAt(event.position, _centres);
      final chosen = over == null ? null : _choices[over];
      _finish();
      chosen?.run();
      return;
    }
    // Sliding off the button before letting go takes the tap back.
    final box = context.findRenderObject()! as RenderBox;
    final inside = box.size.contains(event.localPosition);
    _finish();
    if (inside) _tap();
  }

  void _cancel(PointerCancelEvent event) {
    if (event.pointer == _pointer) _finish();
  }

  void _finish() {
    _pointer = null;
    _hold.reset();
    _closeMenu();
    setState(() => _pressed = false);
  }

  void _closeMenu() {
    _menu?.remove();
    _menu?.dispose();
    _menu = null;
  }

  void _tap() {
    final tapped = _tapped;
    if (tapped != null) {
      tapped.run();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AdminShellStrings.holdToAdd)),
    );
  }

  @override
  void dispose() {
    _closeMenu();
    _hold.dispose();
    _open.dispose();
    _hovered.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tapped = _tapped;
    final label = tapped == null
        ? AdminShellStrings.add
        : widget.tapLabel ?? tapped.label;
    return Semantics(
      button: true,
      label: label,
      onTap: _tap,
      // A screen reader cannot drag to an icon: each one is its own action.
      customSemanticsActions: {
        for (final action in _choices)
          CustomSemanticsAction(label: action.label): action.run,
      },
      excludeSemantics: true,
      child: Listener(
        key: const Key('nav-add-button'),
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: _cancel,
        child: SizedBox(
          width: _AddButton.width,
          child: Column(
            children: [
              SizedBox.square(
                dimension: _ring,
                child: CustomPaint(
                  foregroundPainter: _HoldRingPainter(_hold),
                  child: Center(
                    child: AnimatedScale(
                      scale: _pressed ? .92 : 1,
                      duration: _quick,
                      child: Container(
                        key: _discKey,
                        width: _disc,
                        height: _disc,
                        decoration: BoxDecoration(
                          color: AdminPalette.forest,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x33063E2D),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          size: 34,
                          color: Color(0xFFF6DC8C),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AdminPalette.forest,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A ring that closes clockwise from the top while the button is held.
class _HoldRingPainter extends CustomPainter {
  _HoldRingPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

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
