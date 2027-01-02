import '../../../core/localization/jovx_l10n.dart';
import 'dart:async';
import '../../../core/widgets/jovx_member_bar.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_locale.dart';
import 'app_update_controller.dart';
import 'app_update_widgets.dart';
import 'installed_version.dart';

JovxEntryStrings get _strings => JovxEntryStrings(JovxLanguageCodec.fromCode(jovxL10n.localeName));

/// Checks for a newer build when opened, and downloads it on one tap.
class AppUpdateScreen extends ConsumerStatefulWidget {
  const AppUpdateScreen({super.key, this.version = installedVersion});

  final Future<String> Function() version;

  @override
  ConsumerState<AppUpdateScreen> createState() => _AppUpdateScreenState();
}

class _AppUpdateScreenState extends ConsumerState<AppUpdateScreen> {
  late final AppUpdateController controller = ref.read(appUpdateControllerProvider.notifier);
  late final Future<String> version = widget.version();
  bool checking = true;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    // State of a provider cannot change while the tree is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      controller.openPage();
      unawaited(check());
    });
  }

  @override
  void dispose() {
    final leaving = controller;
    Future.microtask(leaving.closePage);
    super.dispose();
  }

  Future<void> check() async {
    setState(() {
      checking = true;
      failed = false;
    });
    final result = await controller.checkNow();
    if (!mounted) return;
    setState(() {
      checking = false;
      failed = result == ManualCheck.failed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appUpdateControllerProvider);
    return Scaffold(
      appBar: JovxMemberBar(title: _strings.updatePageTitle),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
        children: [
          FutureBuilder<String>(
            future: version,
            builder: (context, snapshot) => _card(state, snapshot.data),
          ),
        ],
      ),
    );
  }

  Widget _card(AppUpdateState state, String? installed) {
    final installedLine = installed == null ? null : _strings.updateInstalledVersion(installed);
    if (checking) {
      return AppUpdateCard(
        icon: Icons.sync,
        title: _strings.updateChecking,
        subtitle: installedLine,
        children: const [LinearProgressIndicator()],
      );
    }
    final update = state.update;
    if (state.visible) {
      final downloading = state.stage == AppUpdateStage.downloading;
      return AppUpdateCard(
        icon: downloading ? Icons.downloading : Icons.system_update_outlined,
        title: downloading ? _strings.updateDownloadingTitle : _strings.updateAvailableTitle,
        subtitle: downloading
            ? _strings.updateInstalledVersion(shortVersion(update.versionName))
            : _strings.updateVersionLine(shortVersion(update.versionName), update.megabytes),
        children: [
          if (update.requiredAfter != null) ...[
            Center(child: AppUpdateDeadline(_strings.updateRequiredAfter(update.requiredAfter!))),
            const SizedBox(height: 12),
          ],
          AppUpdateActions(
            state: state,
            strings: _strings,
            onUpdate: controller.start,
            onBrowser: controller.openInBrowser,
            onCancel: controller.cancel,
          ),
        ],
      );
    }
    return AppUpdateCard(
      icon: failed ? Icons.cloud_off_outlined : Icons.check_circle_outline,
      title: failed ? _strings.updateCheckFailed : _strings.updateUpToDate,
      subtitle: installedLine,
      children: [
        OutlinedButton.icon(
          onPressed: check,
          style: OutlinedButton.styleFrom(foregroundColor: JovxColors.evergreen),
          icon: const Icon(Icons.refresh),
          label: Text(_strings.updateCheckAgain),
        ),
      ],
    );
  }
}
