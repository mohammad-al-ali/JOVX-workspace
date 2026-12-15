import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_store_strings.dart';

/// The wide shortcut card on the Store, such as the way into the points store.
class StoreShortcutCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;

  const StoreShortcutCard({super.key, required this.title, required this.subtitle,
    required this.icon, required this.background, required this.foreground,
    required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final height = 108.0 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final symbol = Icon(icon, color: foreground, size: 30);
    // At least this tall, and as tall as its words need: large text on a
    // narrow screen wraps onto more lines instead of overflowing.
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Material(
        color: background, borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topRight, end: Alignment.bottomLeft,
            colors: [Color.lerp(background, Colors.white, .15)!,
              background, Color.lerp(background, Colors.black, .09)!],
          )),
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(children: [
                Container(width: 54, height: 54,
                  decoration: BoxDecoration(color: foreground.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(18)),
                  child: Center(child: symbol)),
                const SizedBox(width: 16),
                Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: TextStyle(color: foreground, fontSize: 19, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    Text(subtitle, style: TextStyle(color: foreground, fontSize: 12, height: 1.4)),
                  ])),
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 22, color: foreground),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class StoreEmptyCatalogCard extends StatelessWidget {
  const StoreEmptyCatalogCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: JovxColors.lightGray.withValues(alpha: .85)),
        boxShadow: [
          BoxShadow(
            color: JovxColors.evergreen.withValues(alpha: .045),
            blurRadius: 24,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: const BoxDecoration(
              color: JovxColors.mintSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 34,
              color: JovxColors.evergreen,
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            JovxStoreStrings.emptyTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: JovxColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            JovxStoreStrings.emptyBody,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: JovxColors.gray,
              fontSize: 13,
              height: 1.55,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: JovxColors.warmSoft.withValues(alpha: .62),
              borderRadius: BorderRadius.circular(JovxRadii.pill),
            ),
            child: const Text(
              JovxStoreStrings.emptyNote,
              style: TextStyle(
                color: JovxColors.evergreen,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StoreMessageCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onPressed;

  const StoreMessageCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.ml),
        child: Column(
          children: [
            Icon(icon, size: 38),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text(body, textAlign: TextAlign.center),
            if (action != null && onPressed != null) ...[
              const SizedBox(height: 12),
              FilledButton(onPressed: onPressed, child: Text(action!)),
            ],
          ],
        ),
      ),
    );
  }
}
