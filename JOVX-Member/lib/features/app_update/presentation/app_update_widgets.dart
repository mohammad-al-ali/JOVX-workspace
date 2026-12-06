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
                        style: const TextStyle(color: JovxColors.mint, fontSize: 12),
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

/// Progress, the outcome of an attempt, and the buttons of an offered update.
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
    final busy = state.stage == AppUpdateStage.downloading || state.stage == AppUpdateStage.installing;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.stage == AppUpdateStage.downloading) ...[
          LinearProgressIndicator(value: state.progress > 0 ? state.progress : null),
          const SizedBox(height: 8),
          Text(
            strings.updateDownloading((state.progress * 100).round()),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          if (onCancel != null)
            TextButton(
              key: const Key('app-update-cancel'),
              onPressed: onCancel,
              child: Text(strings.updateCancel),
            ),
          const SizedBox(height: 14),
        ],
        if (state.stage == AppUpdateStage.installing) ...[
          Text(strings.updateInstallHint, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          const SizedBox(height: 14),
        ],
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
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton(
          onPressed: busy ? null : onUpdate,
          child: Text(state.stage == AppUpdateStage.failed ? strings.updateRetry : strings.updateNow),
        ),
        if (onLater != null) ...[
          const SizedBox(height: 4),
          TextButton(onPressed: busy ? null : onLater, child: Text(strings.updateLater)),
        ],
        if (state.offersBrowser) ...[
          const SizedBox(height: 6),
          OutlinedButton(onPressed: busy ? null : onBrowser, child: Text(strings.updateOpenInBrowser)),
        ],
      ],
    );
  }
}
