import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_locale.dart';
import 'app_update_screen.dart';
import 'installed_version.dart';

JovxEntryStrings get _strings => JovxEntryStrings(JovxLanguageCodec.fromCode(jovxL10n.localeName));

/// The account screen's row that opens the update page and shows the installed
/// version. The screen places it inside one of its cards.
class AppUpdateTile extends StatefulWidget {
  const AppUpdateTile({super.key, required this.leading, this.version = installedVersion});

  final Widget leading;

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
            leading: widget.leading,
            title: Text(_strings.updatePageTitle),
            subtitle: installed == null ? null : Text(_strings.updateInstalledVersion(installed)),
            trailing: const Icon(Icons.chevron_right, color: JovxColors.emerald),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => AppUpdateScreen(version: widget.version)),
            ),
          );
        },
      );
}
