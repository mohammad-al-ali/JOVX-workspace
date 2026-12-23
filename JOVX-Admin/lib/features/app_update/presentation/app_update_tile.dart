import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import 'app_update_strings.dart';
import 'installed_version.dart';

const _strings = AppUpdateStrings();

/// The account sheet's row that leads to the update page and shows the installed version.
/// The sheet decides what a tap does: it closes itself before the page opens.
class AppUpdateTile extends StatefulWidget {
  const AppUpdateTile({super.key, required this.leading, required this.onTap, this.version = installedVersion});

  final Widget leading;
  final VoidCallback onTap;

  /// Injected by tests.
  final Future<String> Function() version;

  @override
  State<AppUpdateTile> createState() => _AppUpdateTileState();
}

class _AppUpdateTileState extends State<AppUpdateTile> {
  late final Future<String> version = widget.version();

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
        future: version,
        builder: (context, snapshot) {
          final installed = snapshot.data;
          return ListTile(
            key: const Key('app-update-row'),
            contentPadding: EdgeInsets.zero,
            leading: widget.leading,
            title: Text(_strings.updatePageTitle),
            subtitle: installed == null ? null : Text(_strings.updateInstalledVersion(installed)),
            trailing: const Icon(Icons.chevron_left, color: AdminPalette.emerald),
            onTap: widget.onTap,
          );
        },
      );
}
