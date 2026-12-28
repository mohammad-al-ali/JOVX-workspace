import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/admin_tokens.dart';
import 'admin_shell_strings.dart';

/// One thing the «+» button can create.
class AdminQuickAction {
  const AdminQuickAction({
    required this.id,
    required this.label,
    required this.icon,
    required this.run,
  });

  final String id;
  final String label;
  final IconData icon;
  final VoidCallback run;
}

const _inner = 3;
const _itemWidth = 84.0;
const _circle = 54.0;

/// From the top of the circle to the bottom of a two-line label.
const _itemHeight = 92.0;

/// Degrees from the right-hand horizontal, in the order the actions come.
List<double> _angles(int count, {required bool inner}) => switch (count) {
  1 => const [90],
  2 => const [60, 120],
  3 => inner ? const [90, 30, 150] : const [45, 90, 135],
  _ => const [34, 70, 110, 146],
};

/// The centre of each action's circle, in arcs around [anchor] (the centre of
/// the «+» button, in screen coordinates). The first three sit on the inner
/// arc, closest to the thumb; the rest on the outer one.
List<Offset> adminQuickActionCentres(
  int count, {
  required Offset anchor,
  required double width,
}) {
  final reach = math.min(anchor.dx, width - anchor.dx) - _itemWidth / 2;
  final rings = [math.min(count, _inner), math.max(count - _inner, 0)];
  return [
    for (final (ring, members) in rings.indexed)
      for (var index = 0; index < members; index++)
        () {
          final inner = ring == 0;
          final angle =
              _angles(members, inner: inner)[index] * math.pi / 180;
          return anchor +
              Offset(
                math.cos(angle) * math.min(inner ? 108.0 : 200.0, reach),
                -math.sin(angle) * (inner ? 112.0 : 228.0),
              );
        }(),
  ];
}

/// The action under [finger], or null when it is over none of them.
int? adminQuickActionAt(Offset finger, List<Offset> centres) {
  for (final (index, centre) in centres.indexed) {
    final area = Rect.fromLTWH(
      centre.dx - _itemWidth / 2,
      centre.dy - _circle / 2,
      _itemWidth,
      _itemHeight,
    );
    if (area.contains(finger)) return index;
  }
  return null;
}

/// The arc of actions shown while «+» is held. It only draws: the finger that
/// opened it stays with the button, which says what is under it.
class AdminQuickActionArc extends StatelessWidget {
  const AdminQuickActionArc({
    super.key,
    required this.actions,
    required this.anchor,
    required this.centres,
    required this.hovered,
    required this.animation,
  });

  final List<AdminQuickAction> actions;
  final Offset anchor;
  final List<Offset> centres;
  final ValueNotifier<int?> hovered;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final curve = CurveTween(curve: Curves.easeOutBack).animate(animation);
    final top = centres.fold(anchor.dy, (top, c) => math.min(top, c.dy));
    return IgnorePointer(
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: Listenable.merge([animation, hovered]),
          builder: (context, _) => Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(
                  color: const Color(0xB306271D).withValues(
                    alpha: .7 * animation.value.clamp(0, 1),
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                top: math.max(top - _circle / 2 - 44, 24),
                child: const Text(
                  AdminShellStrings.releaseToChoose,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
              for (final (index, action) in actions.indexed)
                Positioned(
                  left:
                      Offset.lerp(anchor, centres[index], curve.value)!.dx -
                      _itemWidth / 2,
                  top:
                      Offset.lerp(anchor, centres[index], curve.value)!.dy -
                      _circle / 2,
                  width: _itemWidth,
                  child: _ActionItem(
                    action: action,
                    hovered: hovered.value == index,
                  ),
                ),
              // Letting go here, or anywhere else off the icons, does nothing.
              Positioned(
                left: anchor.dx - 29,
                top: anchor.dy - 29,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: const BoxDecoration(
                    color: AdminPalette.surface,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: AdminPalette.forest,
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

class _ActionItem extends StatelessWidget {
  const _ActionItem({required this.action, required this.hovered});

  final AdminQuickAction action;
  final bool hovered;

  @override
  Widget build(BuildContext context) => Column(
    key: Key('quick-action-${action.id}'),
    mainAxisSize: MainAxisSize.min,
    children: [
      AnimatedScale(
        scale: hovered ? 1.22 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: _circle,
          height: _circle,
          decoration: BoxDecoration(
            color: hovered ? AdminPalette.gold : AdminPalette.surface,
            shape: BoxShape.circle,
          ),
          child: Icon(action.icon, color: AdminPalette.forest, size: 26),
        ),
      ),
      const SizedBox(height: AdminSpace.xs),
      Text(
        action.label,
        maxLines: 2,
        textAlign: TextAlign.center,
        textScaler: MediaQuery.textScalerOf(
          context,
        ).clamp(maxScaleFactor: 1.2),
        style: TextStyle(
          color: hovered ? AdminPalette.goldSoft : Colors.white,
          fontSize: 12,
          height: 1.25,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}
