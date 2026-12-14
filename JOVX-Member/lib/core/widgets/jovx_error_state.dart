import 'package:flutter/material.dart';

import '../design/jovx_colors.dart';
import '../design/jovx_component_metrics.dart';
import '../design/jovx_radius.dart';
import '../design/jovx_spacing.dart';
import '../design/jovx_typography.dart';
import '../localization/jovx_common_strings.dart';

/// How a [JovxErrorState] is laid out.
enum JovxErrorLayout {
  /// A bordered [Card] with the content centred: the usual error of a section
  /// of a page (partners, savings, points, offers, support, profile).
  card,

  /// One tinted row with a small retry button at its end: for an error above
  /// content that is still usable (card page, notifications).
  banner,

  /// No surface, centred in the space it gets, larger icon: the error of a
  /// whole page that has nothing else to show (rewards, grocery orders).
  page,
}

/// The one error view of the member app: an icon, a message and, when there is
/// something to retry, a retry button. Replaces the ad hoc `cloud_off` /
/// `error_outline` cards of the screens.
///
/// Built only from `core/design` tokens. The retry label defaults to
/// [JovxCommonStrings.retry]; a screen that has its own wording passes it.
class JovxErrorState extends StatelessWidget {
  const JovxErrorState({
    super.key,
    required this.message,
    this.title,
    this.onRetry,
    this.retryEnabled = true,
    this.retryLabel = JovxCommonStrings.retry,
    this.icon = Icons.cloud_off_outlined,
    this.layout = JovxErrorLayout.card,
  });

  /// What went wrong, already phrased for the member.
  final String message;

  /// Optional bold line above [message].
  final String? title;

  /// Called when the member taps retry. No retry button when null.
  final VoidCallback? onRetry;

  /// False while a reload is already running: the button is shown but off.
  final bool retryEnabled;

  final String retryLabel;
  final IconData icon;
  final JovxErrorLayout layout;

  /// Key of the retry button, for tests.
  static const retryKey = Key('jovx-error-retry');

  @override
  Widget build(BuildContext context) => switch (layout) {
    JovxErrorLayout.card => _buildCard(),
    JovxErrorLayout.banner => _buildBanner(),
    JovxErrorLayout.page => _buildPage(),
  };

  Widget _buildCard() => Card(
    child: Padding(
      padding: const EdgeInsetsDirectional.all(JovxSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 36, color: JovxColors.error),
          const SizedBox(height: JovxSpacing.xs),
          if (title != null) ...[
            Text(
              title!,
              textAlign: TextAlign.center,
              style: JovxTypography.bodyStrong,
            ),
            const SizedBox(height: JovxSpacing.xxs),
          ],
          Text(
            message,
            textAlign: TextAlign.center,
            style: JovxTypography.body,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: JovxSpacing.sm),
            _filledRetry(),
          ],
        ],
      ),
    ),
  );

  Widget _buildBanner() => Container(
    padding: const EdgeInsetsDirectional.all(JovxSpacing.sm),
    decoration: BoxDecoration(
      color: JovxColors.errorSoft,
      borderRadius: BorderRadius.circular(JovxRadii.md),
    ),
    child: Row(
      children: [
        Icon(icon, color: JovxColors.error),
        const SizedBox(width: JovxSpacing.xs),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null) Text(title!, style: JovxTypography.bodyStrong),
              Text(
                message,
                style: JovxTypography.label.copyWith(
                  color: title == null ? JovxColors.error : JovxColors.gray,
                ),
              ),
            ],
          ),
        ),
        if (onRetry != null) _bannerRetry(),
      ],
    ),
  );

  Widget _buildPage() => Center(
    child: Padding(
      padding: const EdgeInsetsDirectional.all(JovxSpacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: JovxColors.error),
            const SizedBox(height: JovxSpacing.md),
            if (title != null) ...[
              Text(
                title!,
                textAlign: TextAlign.center,
                style: JovxTypography.h3,
              ),
              const SizedBox(height: JovxSpacing.xs),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: JovxTypography.body.copyWith(color: JovxColors.gray),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: JovxSpacing.lg),
              _filledRetry(),
            ],
          ],
        ),
      ),
    ),
  );

  VoidCallback? get _handler => retryEnabled ? onRetry : null;

  Widget _filledRetry() => _retrySemantics(
    FilledButton.icon(
      key: retryKey,
      onPressed: _handler,
      icon: const Icon(Icons.refresh),
      label: Text(retryLabel),
    ),
  );

  Widget _bannerRetry() => _retrySemantics(
    TextButton(
      key: retryKey,
      onPressed: _handler,
      style: TextButton.styleFrom(
        minimumSize: const Size.square(JovxComponentMetrics.touchTarget),
      ),
      child: Text(retryLabel),
    ),
  );

  /// The button speaks as one "retry" button, whichever look it has.
  Widget _retrySemantics(Widget button) => Semantics(
    container: true,
    button: true,
    enabled: _handler != null,
    label: retryLabel,
    onTap: _handler,
    excludeSemantics: true,
    child: button,
  );
}
