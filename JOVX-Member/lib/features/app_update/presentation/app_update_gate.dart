import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_locale.dart';
import 'app_update_controller.dart';
import 'app_update_widgets.dart';
import 'installed_version.dart';

/// Checks for an update when the app starts and when it returns to the foreground,
/// and shows the prompt over [child]: a dismissible card for an optional update,
/// a full-screen wall for a required one.
class AppUpdateGate extends ConsumerStatefulWidget {
  const AppUpdateGate({super.key, required this.strings, required this.textDirection, required this.child});

  final JovxEntryStrings strings;
  final TextDirection textDirection;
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
    final blocking = state.blocking;
    // The tree keeps one shape whatever the state, so the app underneath is never rebuilt
    // from scratch when the prompt comes or goes.
    return Stack(
      fit: StackFit.expand,
      children: [
        // A required update takes the whole screen: nothing underneath can be used.
        ExcludeSemantics(
          excluding: blocking,
          child: ExcludeFocus(
            excluding: blocking,
            child: IgnorePointer(ignoring: blocking, child: widget.child),
          ),
        ),
        if (state.prompting) _overlay(context, state) else const SizedBox.shrink(),
      ],
    );
  }

  Widget _overlay(BuildContext context, AppUpdateState state) {
    final controller = ref.read(appUpdateControllerProvider.notifier);
    final prompt = Directionality(
      textDirection: widget.textDirection,
      child: AppUpdatePrompt(
        state: state,
        strings: widget.strings,
        onUpdate: controller.start,
        onLater: controller.postpone,
        onBrowser: controller.openInBrowser,
        onCancel: controller.cancel,
      ),
    );
    if (state.blocking) {
      return Positioned.fill(
        child: Material(
          color: Theme.of(context).colorScheme.surface,
          child: SafeArea(child: Center(child: prompt)),
        ),
      );
    }
    return Positioned(
      left: 12,
      right: 12,
      bottom: 12,
      child: SafeArea(
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: prompt,
        ),
      ),
    );
  }
}

/// The automatic prompt: a card at the bottom for an optional update, the
/// whole screen for a required one.
class AppUpdatePrompt extends StatelessWidget {
  const AppUpdatePrompt({
    super.key,
    required this.state,
    required this.strings,
    required this.onUpdate,
    required this.onLater,
    required this.onBrowser,
    required this.onCancel,
  });

  final AppUpdateState state;
  final JovxEntryStrings strings;
  final VoidCallback onUpdate;
  final VoidCallback onLater;
  final VoidCallback onBrowser;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final update = state.update;
    final downloading = state.stage == AppUpdateStage.downloading;
    // While downloading, the size is under the bar, so this line names the version only.
    final versionLine = downloading
        ? strings.updateInstalledVersion(shortVersion(update.versionName))
        : strings.updateVersionLine(shortVersion(update.versionName), update.megabytes);
    final actions = AppUpdateActions(
      state: state,
      strings: strings,
      onUpdate: onUpdate,
      onLater: update.isRequired ? null : onLater,
      onBrowser: onBrowser,
      onCancel: onCancel,
    );
    return ConstrainedBox(
      // Large text scales scroll inside the prompt instead of overflowing the screen.
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
      child: SingleChildScrollView(
        padding: update.isRequired ? const EdgeInsets.all(16) : EdgeInsets.zero,
        child: update.isRequired
            ? AppUpdateCard(
                icon: Icons.lock_outline,
                title: strings.updateRequiredTitle,
                subtitle: versionLine,
                children: [
                  Text(strings.updateRequiredBody, textAlign: TextAlign.center),
                  const SizedBox(height: 14),
                  actions,
                ],
              )
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        AppUpdateIcon(downloading ? Icons.downloading : Icons.system_update_outlined),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                downloading ? strings.updateDownloadingTitle : strings.updateAvailableTitle,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                versionLine,
                                style: const TextStyle(color: JovxColors.gray, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (update.requiredAfter != null) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: AppUpdateDeadline(strings.updateRequiredAfter(update.requiredAfter!)),
                      ),
                    ],
                    const SizedBox(height: 14),
                    actions,
                  ],
                ),
              ),
      ),
    );
  }
}
