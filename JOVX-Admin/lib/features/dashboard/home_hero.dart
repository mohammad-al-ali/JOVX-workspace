import 'package:flutter/material.dart';

import '../../core/theme/admin_tokens.dart';
import 'home_task_strings.dart';

/// The top of Home: a greeting and how much work waits for a decision.
class HomeHero extends StatelessWidget {
  const HomeHero({
    super.key,
    required this.name,
    required this.waiting,
    this.more = false,
    this.failed = false,
    this.hour,
  });

  /// The signed-in account; empty shows the greeting alone.
  final String name;

  /// Everything that waits, added up; null until the first count arrives.
  final int? waiting;

  /// The server has more than was counted.
  final bool more;

  /// No count could be read.
  final bool failed;

  /// The hour of the day, for the greeting; the device clock when null.
  final int? hour;

  @override
  Widget build(BuildContext context) {
    final count = waiting;
    final clear = count == 0;
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AdminSpace.md,
        AdminSpace.xs,
        AdminSpace.md,
        AdminSpace.sm,
      ),
      padding: const EdgeInsets.all(AdminSpace.md + AdminSpace.xxs),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AdminPalette.brandHighlight, AdminPalette.forest],
        ),
        borderRadius: BorderRadius.circular(AdminRadius.large),
        boxShadow: AdminElevation.heroShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  HomeTaskStrings.greeting(
                    hour ?? DateTime.now().hour,
                    name,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AdminPalette.onBrandMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AdminSpace.xs),
                if (count == null)
                  Text(
                    failed
                        ? HomeTaskStrings.countFailed
                        : HomeTaskStrings.counting,
                    key: const Key('home-hero-pending'),
                    style: _headline,
                  )
                else if (clear)
                  const Text(
                    HomeTaskStrings.nothingWaits,
                    key: Key('home-hero-clear'),
                    style: _headline,
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$count${more ? '+' : ''}',
                        key: const Key('home-hero-count'),
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          color: AdminPalette.surface,
                          fontSize: 40,
                          height: 1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: AdminSpace.xs),
                      const Flexible(
                        child: Text(
                          HomeTaskStrings.waitsForYou,
                          style: _headline,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: AdminSpace.xxs),
                Text(
                  clear
                      ? HomeTaskStrings.clearDetail
                      : HomeTaskStrings.heroDetail,
                  style: const TextStyle(
                    color: AdminPalette.onBrandMuted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AdminSpace.sm),
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AdminPalette.heroBadge,
              shape: BoxShape.circle,
            ),
            child: Icon(
              clear ? Icons.task_alt : Icons.pending_actions_outlined,
              color: clear ? AdminPalette.emerald : AdminPalette.gold,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  static const _headline = TextStyle(
    color: AdminPalette.surface,
    fontSize: 20,
    height: 1.3,
    fontWeight: FontWeight.w800,
  );
}
