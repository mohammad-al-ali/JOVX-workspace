import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_partner_rating_strings.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../domain/partner_own_ratings_repository.dart';
import 'partner_own_ratings_controller.dart';
import 'partner_rating_row.dart';
import 'partner_ratings_summary_header.dart';

/// The partner's "my ratings" card: totals, the ratings, load more, and the
/// loading, empty and failed states.
///
/// Not mounted yet. It belongs in the partner profile tab ("ملف الشريك"), for
/// the partner owner and the employees the owner lets see it. Partner mode and
/// partner sign-in still run on the legacy system, so there is no Spring partner
/// session to call `GET /api/v1/partner/ratings` with; mount it when they move.
///
/// Give it a [repository] and it keeps its own state, or a [controller] the
/// caller owns (and has loaded or will load). It is a plain column, so it goes
/// inside any scrolling page.
class PartnerOwnRatingsCard extends StatefulWidget {
  const PartnerOwnRatingsCard({super.key, this.repository, this.controller})
      : assert((repository == null) != (controller == null), 'Give a repository or a controller, not both.');

  final PartnerOwnRatingsRepository? repository;
  final PartnerOwnRatingsController? controller;

  @override
  State<PartnerOwnRatingsCard> createState() => _PartnerOwnRatingsCardState();
}

class _PartnerOwnRatingsCardState extends State<PartnerOwnRatingsCard> {
  PartnerOwnRatingsController? _own;

  PartnerOwnRatingsController get controller => widget.controller ?? _own!;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(PartnerOwnRatingsCard old) {
    super.didUpdateWidget(old);
    if (old.repository != widget.repository || old.controller != widget.controller) {
      _own?.dispose();
      _own = null;
      _start();
    }
  }

  void _start() {
    final repository = widget.repository;
    if (widget.controller != null || repository == null) return;
    _own = PartnerOwnRatingsController(repository: repository)..load();
  }

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => Column(
          key: const Key('partner-own-ratings'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.star_rounded, size: 20, color: JovxColors.warmAccent),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    JovxPartnerRatingStrings.ownTitle,
                    style: TextStyle(color: JovxColors.evergreen, fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ..._body(),
          ],
        ),
      );

  List<Widget> _body() {
    final failure = controller.failure;
    if (!controller.loaded) {
      if (!controller.loading && failure != null) {
        return [_LoadFailed(message: _message(failure), onRetry: controller.load)];
      }
      return const [
        Padding(
          key: Key('partner-own-ratings-loading'),
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (controller.summary.count == 0 && controller.items.isEmpty) {
      return const [
        JovxEmptyState(
          key: Key('partner-own-ratings-empty'),
          icon: Icons.star_border_rounded,
          title: JovxPartnerRatingStrings.ownEmptyTitle,
          subtitle: JovxPartnerRatingStrings.ownEmptySubtitle,
        ),
      ];
    }
    final items = controller.items;
    return [
      // A failed reload keeps the earlier answer and says so above it.
      if (!controller.loading && failure != null) ...[
        _LoadFailed(message: _message(failure), onRetry: controller.load),
        const SizedBox(height: 10),
      ],
      PartnerRatingsSummaryHeader(summary: controller.summary),
      if (items.isNotEmpty)
        Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: JovxColors.white,
            borderRadius: BorderRadius.circular(JovxRadii.lg),
            border: Border.all(color: JovxColors.lightGray),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < items.length; index++) ...[
                if (index > 0) const Divider(height: 1, color: JovxColors.lightGray),
                PartnerRatingRow(key: Key('partner-own-rating-item-$index'), item: items[index]),
              ],
            ],
          ),
        ),
      if (controller.loadMoreFailed)
        const Padding(
          key: Key('partner-own-ratings-more-failed'),
          padding: EdgeInsets.only(top: 6),
          child: Text(
            JovxPartnerRatingStrings.loadMoreFailed,
            textAlign: TextAlign.center,
            style: TextStyle(color: JovxColors.gray, fontSize: 12),
          ),
        ),
      if (controller.hasMore) ...[
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('partner-own-ratings-more'),
          onPressed: controller.loadingMore ? null : controller.loadMore,
          child: controller.loadingMore
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text(JovxPartnerRatingStrings.loadMore),
        ),
      ],
    ];
  }

  static String _message(PartnerOwnRatingsFailure failure) => switch (failure) {
        PartnerOwnRatingsFailure.signedOut => JovxPartnerRatingStrings.ownSignedOut,
        PartnerOwnRatingsFailure.forbidden => JovxPartnerRatingStrings.ownForbidden,
        PartnerOwnRatingsFailure.partnerNotFound => JovxPartnerRatingStrings.ownPartnerNotFound,
        PartnerOwnRatingsFailure.network => JovxPartnerRatingStrings.errorNetwork,
        PartnerOwnRatingsFailure.other => JovxPartnerRatingStrings.ownLoadFailed,
      };
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
        key: const Key('partner-own-ratings-failed'),
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: JovxColors.gray, fontSize: 13),
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            key: const Key('partner-own-ratings-retry'),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text(JovxPartnerRatingStrings.retry),
          ),
        ],
      );
}
