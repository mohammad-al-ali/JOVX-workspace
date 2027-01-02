import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_locale.dart';
import '../domain/app_update.dart';
import 'app_update_controller.dart';

/// The rounded icon square used by the rows of the account screens.
class AppUpdateIcon extends StatelessWidget {
  const AppUpdateIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: JovxColors.mintSoft,
          borderRadius: BorderRadius.circular(JovxRadii.sm),
        ),
        child: Icon(icon, color: JovxColors.emerald, size: 20),
      );
}

/// A card with a dark head (icon, title, line under it) and a body.
class AppUpdateCard extends StatelessWidget {
  const AppUpdateCard({super.key, required this.icon, required this.title, this.subtitle, required this.children});

  final IconData icon;
  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: JovxColors.evergreen,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 26),
                child: Column(
                  children: [
                    Icon(icon, size: 46, color: JovxColors.mint),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ],
        ),
      );
}

/// The date after which an optional update is required.
class AppUpdateDeadline extends StatelessWidget {
  const AppUpdateDeadline(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(color: JovxColors.warmSoft, borderRadius: BorderRadius.circular(JovxRadii.sm)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Text(text, style: const TextStyle(color: JovxColors.charcoal, fontSize: 12)),
        ),
      );
}

/// What an offered update lets the member do right now, one stage at a time: nothing that
/// cannot be pressed is shown.
///
/// - offered: "update now" (or "continue download" when an earlier attempt left bytes), "later";
/// - downloading: the bar, how much has arrived, and "stop download" only;
/// - installing: a line pointing at the system dialog, no buttons;
/// - failed: the reason, "try again" or "continue download", "later", and the browser once it is offered.
class AppUpdateActions extends StatelessWidget {
  const AppUpdateActions({
    super.key,
    required this.state,
    required this.strings,
    required this.onUpdate,
    required this.onBrowser,
    this.onLater,
    this.onCancel,
  });

  final AppUpdateState state;
  final JovxEntryStrings strings;
  final VoidCallback onUpdate;
  final VoidCallback onBrowser;

  /// Absent when the update cannot be postponed, or on the update page.
  final VoidCallback? onLater;

  /// Stops the running download; shown only while downloading.
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = theme.textTheme.bodySmall;
    final update = state.update;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: switch (state.stage) {
        AppUpdateStage.downloading => [
            AppUpdateProgress(update: update, progress: state.progress, strings: strings),
            const SizedBox(height: 4),
            Text(strings.updateDownloadHint, textAlign: TextAlign.center, style: note),
            if (onCancel != null) ...[
              const SizedBox(height: 14),
              OutlinedButton(
                key: const Key('app-update-cancel'),
                onPressed: onCancel,
                child: Text(strings.updateCancel),
              ),
            ],
          ],
        AppUpdateStage.installing => [
            _bar(null),
            const SizedBox(height: 10),
            Text(strings.updateInstallHint, textAlign: TextAlign.center, style: note),
          ],
        _ => [
            if (state.stage == AppUpdateStage.failed) ...[
              Text(
                switch (state.failure) {
                  AppUpdateFailureKind.timeout => strings.updateFailedTimeout,
                  AppUpdateFailureKind.offline => strings.updateFailedOffline,
                  AppUpdateFailureKind.tooLarge => strings.updateFailedTooLarge,
                  AppUpdateFailureKind.storage => strings.updateFailedStorage,
                  AppUpdateFailureKind.integrity => strings.updateFailedIntegrity,
                  AppUpdateFailureKind.install => strings.updateFailedInstall,
                  _ => strings.updateFailedNetwork,
                },
                textAlign: TextAlign.center,
                style: note?.copyWith(color: theme.colorScheme.error),
              ),
              const SizedBox(height: 12),
            ],
            if (_resumes) ...[
              _bar(state.progress),
              const SizedBox(height: 8),
              Text(
                strings.updateKept(_megabytes(update, state.progress), _megabytes(update, 1)),
                textAlign: TextAlign.center,
                style: note,
              ),
              const SizedBox(height: 12),
            ],
            FilledButton(
              onPressed: onUpdate,
              child: Text(
                _resumes
                    ? strings.updateResume
                    : state.stage == AppUpdateStage.failed
                        ? strings.updateRetry
                        : strings.updateNow,
              ),
            ),
            if (onLater != null) ...[
              const SizedBox(height: 4),
              TextButton(onPressed: onLater, child: Text(strings.updateLater)),
            ],
            if (state.offersBrowser) ...[
              const SizedBox(height: 6),
              OutlinedButton(onPressed: onBrowser, child: Text(strings.updateOpenInBrowser)),
            ],
          ],
      },
    );
  }

  /// An earlier attempt left part of the file on the phone: the next one continues after it.
  bool get _resumes => state.progress > 0 && state.progress < 1;
}

/// One decimal, so what has arrived and the total read alike and are seen to move.
String _megabytes(AppUpdate update, double progress) => update.megabytesAt(progress).toStringAsFixed(1);

Widget _bar(double? value) => ClipRRect(
      borderRadius: BorderRadius.circular(JovxRadii.sm),
      child: LinearProgressIndicator(value: value, minHeight: 12),
    );

/// The running download in large figures: the percentage, the bar and the megabytes that
/// have arrived, counting smoothly from one report to the next.
class AppUpdateProgress extends StatelessWidget {
  const AppUpdateProgress({super.key, required this.update, required this.progress, required this.strings});

  final AppUpdate update;

  /// 0..1.
  final double progress;
  final JovxEntryStrings strings;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween<double>(end: progress),
        duration: const Duration(milliseconds: 400),
        builder: (context, shown, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              // Left to right, so the percent sign stays after the number. The small
              // addition keeps 29% from reading 28% through floating point.
              '\u2066${(shown * 100 + 1e-9).floor()}%\u2069',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            _bar(shown > 0 ? shown : null),
            const SizedBox(height: 10),
            Text(
              strings.updateDownloaded(_megabytes(update, shown), _megabytes(update, 1)),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
}
