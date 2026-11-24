import 'package:flutter/material.dart';

/// The owner-approved Admin identity, shared by login, loading and app headers.
class AdminBrandMark extends StatelessWidget {
  const AdminBrandMark({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/branding/app_icon.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        semanticLabel: 'JOVX Admin',
        filterQuality: FilterQuality.high,
      );
}
