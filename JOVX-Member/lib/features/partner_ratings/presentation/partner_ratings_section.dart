import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_partner_rating_strings.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../domain/partner_ratings_repository.dart';
import 'partner_rating_sheet.dart';
import 'partner_ratings_controller.dart';
import 'partner_ratings_summary_header.dart';
import 'rating_stars.dart';

/// A partner's ratings: totals, the list, and the button to rate or edit.
///
/// Give it a [repository] and it keeps its own state, or a [controller] the
/// caller owns (and has loaded or will load). It is a plain column, so it goes
/// inside any scrolling page.
class PartnerRatingsSection extends StatefulWidget {
  const PartnerRatingsSection({
    super.key,
    required this.partnerId,
    this.repository,
    this.controller,
    this.signedIn,
  }) : assert((repository == null) != (controller == null), 'Give a repository or a controller, not both.');

  final String partnerId;
  final PartnerRatingsRepository? repository;
  final PartnerRatingsController? controller;

  /// Whether somebody is signed in, as the caller knows it. False makes the
  /// rate button ask for a sign-in instead of opening the form; null (unknown)
  /// opens the form and leaves the answer to the server.
  final bool? signedIn;

  @override
  State<PartnerRatingsSection> createState() => _PartnerRatingsSectionState();
}

class _PartnerRatingsSectionState extends State<PartnerRatingsSection> {
  PartnerRatingsController? _own;
  bool _opening = false;

  PartnerRatingsController get controller => widget.controller ?? _own!;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(PartnerRatingsSection old) {
    super.didUpdateWidget(old);
    if (old.partnerId != widget.partnerId ||
        old.repository != widget.repository ||
        old.controller != widget.controller) {
      _own?.dispose();
      _own = null;
      _start();
    }
  }

  void _start() {
    final repository = widget.repository;
    if (widget.controller != null || repository == null) return;
    _own = PartnerRatingsController(repository: repository, partnerId: widget.partnerId)..load();
  }

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  Future<void> _rate() async {
    if (widget.signedIn == false) {
      showJovxSnack(context, JovxPartnerRatingStrings.errorAuthRequired);
      return;
    }
    // An own rating that could not be read is asked for again, so the form
    // does not open empty for a member who has already rated.
    if (controller.mineLoadFailed) {
      setState(() => _opening = true);
      await controller.retryMine();
      if (!mounted) return;
      setState(() => _opening = false);
    }
    final saved = await showPartnerRatingSheet(context, controller: controller);
    if (saved && mounted) showJovxSnack(context, JovxPartnerRatingStrings.saved);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => Column(
          key: const Key('partner-ratings-section'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              JovxPartnerRatingStrings.sectionTitle,
              style: TextStyle(color: JovxColors.evergreen, fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            ..._body(),
          ],
        ),
      );

  List<Widget> _body() {
    if (!controller.loaded) {
      if (!controller.loading && controller.partnerUnavailable) {
        return const [
          Text(
            JovxPartnerRatingStrings.unavailable,
            key: Key('partner-ratings-unavailable'),
            style: TextStyle(color: JovxColors.gray, fontSize: 13),
          ),
        ];
      }
      if (!controller.loading && controller.loadFailed) return [_LoadFailed(onRetry: controller.load)];
      return const [
        Padding(
          key: Key('partner-ratings-loading'),
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    final mine = controller.mine;
    final items = controller.items;
    return [
      if (controller.summary.count == 0)
        const JovxEmptyState(
          key: Key('partner-ratings-empty'),
          icon: Icons.star_border_rounded,
          title: JovxPartnerRatingStrings.emptyTitle,
          subtitle: JovxPartnerRatingStrings.emptySubtitle,
        )
      else
        PartnerRatingsSummaryHeader(summary: controller.summary),
      if (mine != null && mine.hidden) ...[
        const SizedBox(height: 10),
        const _HiddenNote(),
      ],
      const SizedBox(height: 10),
      FilledButton.icon(
        key: const Key('partner-rating-open'),
        onPressed: _opening ? null : _rate,
        icon: Icon(mine == null ? Icons.star_outline_rounded : Icons.edit_outlined),
        label: Text(mine == null ? JovxPartnerRatingStrings.rate : JovxPartnerRatingStrings.editRating),
      ),
      for (var index = 0; index < items.length; index++) ...[
        if (index == 0) const SizedBox(height: 6) else const Divider(height: 1, color: JovxColors.lightGray),
        _RatingRow(key: Key('partner-rating-item-$index'), item: items[index]),
      ],
      if (controller.loadMoreFailed)
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            JovxPartnerRatingStrings.loadMoreFailed,
            textAlign: TextAlign.center,
            style: TextStyle(color: JovxColors.gray, fontSize: 12),
          ),
        ),
      if (controller.hasMore) ...[
        const SizedBox(height: 6),
        OutlinedButton(
          key: const Key('partner-ratings-more'),
          onPressed: controller.loadingMore ? null : controller.loadMore,
          child: controller.loadingMore
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text(JovxPartnerRatingStrings.loadMore),
        ),
      ],
    ];
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
        key: const Key('partner-ratings-failed'),
        children: [
          const Text(JovxPartnerRatingStrings.loadFailed, style: TextStyle(color: JovxColors.gray, fontSize: 13)),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            key: const Key('partner-ratings-retry'),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text(JovxPartnerRatingStrings.retry),
          ),
        ],
      );
}

/// Tells the member the administration hid their own rating.
class _HiddenNote extends StatelessWidget {
  const _HiddenNote();

  @override
  Widget build(BuildContext context) => Container(
        key: const Key('partner-rating-hidden-note'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: JovxColors.warningSoft,
          borderRadius: BorderRadius.circular(JovxRadii.sm),
        ),
        child: const Row(
          children: [
            Icon(Icons.visibility_off_outlined, size: 18, color: JovxColors.warning),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                JovxPartnerRatingStrings.hiddenByAdministration,
                style: TextStyle(color: JovxColors.charcoal, fontSize: 12),
              ),
            ),
          ],
        ),
      );
}

/// One rating: who, how many stars, why (when given) and when.
class _RatingRow extends StatelessWidget {
  const _RatingRow({super.key, required this.item});

  final PartnerRatingItem item;

  @override
  Widget build(BuildContext context) {
    final reason = item.reasonLabel?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.memberName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: JovxColors.ink, fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _date(item.updatedAt),
                textDirection: TextDirection.ltr,
                style: const TextStyle(color: JovxColors.gray, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 4),
          RatingStars(value: item.stars.toDouble(), size: 15),
          if (reason.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(reason, style: const TextStyle(color: JovxColors.gray, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

String _date(DateTime value) {
  String two(int part) => part.toString().padLeft(2, '0');
  return '${two(value.day)}/${two(value.month)}/${value.year}';
}
