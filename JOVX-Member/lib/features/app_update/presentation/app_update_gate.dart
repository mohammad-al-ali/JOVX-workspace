import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/jovx_locale.dart';
import '../domain/app_update.dart';
import 'app_update_controller.dart';

/// Checks for an update when the app starts and when it returns to the foreground,
/// and shows the prompt over [child]: a dismissible card for an optional update,
/// a full-screen wall for a required one.
class AppUpdateGate extends ConsumerStatefulWidget {
  const AppUpdateGate({super.key, required this.language, required this.child});

  final JovxAppLanguage language;
  final Widget child;

  @override
  ConsumerState<AppUpdateGate> createState() => _AppUpdateGateState();
}

class _AppUpdateGateState extends ConsumerState<AppUpdateGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(appUpdateControllerProvider.notifier).check();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(appUpdateControllerProvider.notifier).check();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appUpdateControllerProvider);
    if (!state.visible) return widget.child;
    final prompt = Directionality(
      textDirection: widget.language.textDirection,
      child: AppUpdatePrompt(
        state: state,
        strings: JovxEntryStrings(widget.language),
        onUpdate: ref.read(appUpdateControllerProvider.notifier).start,
        onLater: ref.read(appUpdateControllerProvider.notifier).postpone,
      ),
    );
    return Stack(
      children: [
        // A required update takes the whole screen: nothing underneath can be used.
        if (state.blocking) ExcludeFocus(child: IgnorePointer(child: widget.child)) else widget.child,
        if (state.blocking)
          Positioned.fill(child: Material(color: Theme.of(context).colorScheme.surface, child: SafeArea(child: Center(child: prompt))))
        else
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: SafeArea(child: Material(elevation: 8, borderRadius: BorderRadius.circular(18), child: prompt)),
          ),
      ],
    );
  }
}

class AppUpdatePrompt extends StatelessWidget {
  const AppUpdatePrompt({
    super.key,
    required this.state,
    required this.strings,
    required this.onUpdate,
    required this.onLater,
  });

  final AppUpdateState state;
  final JovxEntryStrings strings;
  final VoidCallback onUpdate;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final update = state.update;
    final busy = state.stage == AppUpdateStage.downloading || state.stage == AppUpdateStage.installing;
    final megabytes = (update.sizeBytes / (1024 * 1024)).ceil();
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            update.isRequired ? strings.updateRequiredTitle : strings.updateAvailableTitle,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(strings.updateVersionLine(update.versionName, megabytes), style: theme.textTheme.bodyMedium),
          if (update.isRequired) ...[
            const SizedBox(height: 6),
            Text(strings.updateRequiredBody, style: theme.textTheme.bodyMedium),
          ],
          if (update.notes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(update.notes, maxLines: 4, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
          ],
          if (state.stage == AppUpdateStage.downloading) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(value: state.progress > 0 ? state.progress : null),
            const SizedBox(height: 6),
            Text(strings.updateDownloading((state.progress * 100).round()), style: theme.textTheme.bodySmall),
          ],
          if (state.stage == AppUpdateStage.installing) ...[
            const SizedBox(height: 14),
            Text(strings.updateInstallHint, style: theme.textTheme.bodySmall),
          ],
          if (state.stage == AppUpdateStage.failed) ...[
            const SizedBox(height: 10),
            Text(
              switch (state.failure) {
                AppUpdateFailureKind.integrity => strings.updateFailedIntegrity,
                AppUpdateFailureKind.install => strings.updateFailedInstall,
                _ => strings.updateFailedNetwork,
              },
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: busy ? null : onUpdate,
                  child: Text(state.stage == AppUpdateStage.failed ? strings.updateRetry : strings.updateNow),
                ),
              ),
              if (!update.isRequired) ...[
                const SizedBox(width: 10),
                TextButton(onPressed: busy ? null : onLater, child: Text(strings.updateLater)),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
