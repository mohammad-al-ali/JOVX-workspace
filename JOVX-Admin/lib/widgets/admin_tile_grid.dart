import 'package:flutter/material.dart';

import '../core/theme/admin_tokens.dart';

/// Two tiles in a row, as high as their text needs; one in a row when the text
/// is enlarged too much for two.
class AdminTileGrid extends StatelessWidget {
  const AdminTileGrid({super.key, required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    final columns = MediaQuery.textScalerOf(context).scale(14) > 19 ? 1 : 2;
    return Column(
      children: [
        for (var start = 0; start < tiles.length; start += columns)
          Padding(
            padding: EdgeInsets.only(top: start == 0 ? 0 : AdminSpace.xs),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var column = 0; column < columns; column++) ...[
                    if (column > 0) const SizedBox(width: AdminSpace.xs),
                    Expanded(
                      child: start + column < tiles.length
                          ? tiles[start + column]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// One entry of an [AdminTileGrid]: an icon, a label and an optional detail.
/// [marked] draws the eye to it: something waits there.
class AdminTile extends StatelessWidget {
  const AdminTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.detail,
    this.marked = false,
  });

  final IconData icon;
  final String label;
  final String? detail;
  final bool marked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: marked ? AdminPalette.greenSoft : AdminPalette.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AdminRadius.medium),
      side: BorderSide(
        color: marked ? AdminPalette.emerald : AdminPalette.line,
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AdminSpace.sm,
          vertical: AdminSpace.sm,
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: AdminPalette.forest),
            const SizedBox(width: AdminSpace.xs),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  if (detail != null)
                    Text(
                      detail!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: marked ? AdminPalette.success : null,
                        fontWeight: marked ? FontWeight.w700 : null,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
