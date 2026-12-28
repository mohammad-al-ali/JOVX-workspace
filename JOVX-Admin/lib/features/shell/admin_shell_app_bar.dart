import 'package:flutter/material.dart';

import '../../core/brand/admin_brand_mark.dart';
import '../../core/theme/admin_tokens.dart';
import 'admin_shell_strings.dart';

/// The two round buttons of the bar, as in the member app.
final adminBarCircleStyle = IconButton.styleFrom(
  backgroundColor: AdminPalette.greenSoft,
  foregroundColor: AdminPalette.forest,
  side: const BorderSide(color: AdminPalette.line),
  shape: const CircleBorder(),
  fixedSize: const Size.square(40),
  minimumSize: const Size.square(40),
  padding: EdgeInsets.zero,
  iconSize: 23,
);

/// The staff bar: the account at the start (the right in Arabic), the brand in
/// the middle and [bell] at the end, placed like the member app's.
class AdminShellAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AdminShellAppBar({
    super.key,
    required this.onAccount,
    required this.bell,
  });

  final VoidCallback onAccount;
  final Widget bell;

  @override
  Size get preferredSize => const Size.fromHeight(62);

  @override
  Widget build(BuildContext context) => AppBar(
    toolbarHeight: 62,
    automaticallyImplyLeading: false,
    centerTitle: true,
    leadingWidth: 64,
    leading: Center(
      child: IconButton(
        key: const Key('shell-account'),
        tooltip: AdminShellStrings.account,
        style: adminBarCircleStyle,
        onPressed: onAccount,
        icon: const Icon(Icons.person_outline_rounded),
      ),
    ),
    title: Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.rtl,
      children: [
        const AdminBrandMark(size: 30),
        const SizedBox(width: AdminSpace.xs),
        Text(
          'JOVX',
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(
            context,
          ).clamp(maxScaleFactor: 1.2),
          style: const TextStyle(
            color: AdminPalette.forest,
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ],
    ),
    actions: [
      IconButtonTheme(
        data: IconButtonThemeData(style: adminBarCircleStyle),
        child: bell,
      ),
      const SizedBox(width: AdminSpace.sm),
    ],
  );
}
