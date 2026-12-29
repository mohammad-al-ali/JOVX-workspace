import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/admin_filter_sheet.dart';
import '../../../widgets/admin_search_row.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/partner_ratings.dart';
import 'partner_rating_tile.dart';
import 'partner_ratings_moderation_controller.dart';
import 'partner_ratings_strings.dart';
import 'rating_text_dialog.dart';
import 'ratings_action_result.dart';

/// Staff list of partner ratings: filter by status, hide with a reason, restore.
///
/// With [partnerId] the list is fixed to that partner (opened from the partner's details);
/// [partnerName] then titles the screen.
class PartnerRatingsModerationScreen extends ConsumerWidget {
  const PartnerRatingsModerationScreen({
    super.key,
    this.partnerId,
    this.partnerName,
    this.strings = const PartnerRatingsStrings(),
  });

  final String? partnerId;
  final String? partnerName;
  final PartnerRatingsStrings strings;

  Future<void> _hide(BuildContext context, WidgetRef ref, PartnerRating rating) async {
    final controller = ref.read(partnerRatingsModerationControllerProvider(partnerId).notifier);
    RatingsActionResult? result;
    // The dialog stays open, reason kept, until the server accepted it.
    final reason = await showHideRatingDialog(
      context,
      rating: rating,
      strings: strings,
      onSubmit: (text) async {
        final answer = result = await controller.hide(rating.id, text);
        final failure = answer.failure;
        return failure == null ? null : strings.failure(failure);
      },
    );
    if (reason == null || !context.mounted || result?.succeeded != true) return;
    showAdminSnack(context, strings.hideDone);
  }

  Future<void> _restore(BuildContext context, WidgetRef ref, PartnerRating rating) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(strings.restoreTitle),
            content: Text(strings.restoreBody(
              rating.memberName ?? strings.unknownMember,
              rating.partnerName ?? strings.unknownPartner,
            )),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(strings.cancel)),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(strings.restore)),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !context.mounted) return;
    final controller = ref.read(partnerRatingsModerationControllerProvider(partnerId).notifier);
    final result = await controller.restore(rating.id);
    if (!context.mounted || result.ignored) return;
    final failure = result.failure;
    showAdminSnack(context, failure == null ? strings.restoreDone : strings.failure(failure), error: failure != null);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = partnerRatingsModerationControllerProvider(partnerId);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final name = partnerName;
    final failure = state.loadFailure;

    String labelOf(PartnerRatingStatus? value) => switch (value) {
          PartnerRatingStatus.visible => strings.filterVisible,
          PartnerRatingStatus.hidden => strings.filterHidden,
          _ => strings.filterAll,
        };
    Future<void> chooseFilter() async {
      final chosen = await showAdminFilterSheet<PartnerRatingStatus?>(
        context,
        title: strings.filterTitle,
        options: [
          for (final value in const [
            null,
            PartnerRatingStatus.visible,
            PartnerRatingStatus.hidden,
          ])
            (
              value: value,
              label: labelOf(value),
              key: ValueKey('rating-filter-${value?.name ?? 'all'}'),
            ),
        ],
        current: state.filter,
      );
      if (chosen != null) controller.setFilter(chosen.value);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(name == null || name.isEmpty ? strings.moderationTitle : strings.moderationTitleFor(name)),
      ),
      body: RefreshIndicator(
        onRefresh: controller.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: state.filter == null
                      ? const SizedBox.shrink()
                      : Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: InputChip(
                            label: Text(labelOf(state.filter)),
                            onDeleted: () => controller.setFilter(null),
                          ),
                        ),
                ),
                AdminFilterButton(
                  tooltip: strings.filterTitle,
                  onTap: chooseFilter,
                  count: state.filter == null ? 0 : 1,
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final rating in state.ratings)
              PartnerRatingTile(
                key: ValueKey(rating.id),
                rating: rating,
                strings: strings,
                busy: state.isBusy(rating.id),
                showPartner: partnerId == null,
                onHide: () => _hide(context, ref, rating),
                onRestore: () => _restore(context, ref, rating),
              ),
            if (state.loading || state.loadingMore)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (failure != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    Text(strings.failure(failure), textAlign: TextAlign.center),
                    TextButton(onPressed: controller.retry, child: Text(strings.retry)),
                  ],
                ),
              )
            else if (state.ratings.isEmpty)
              EmptyState(strings.emptyRatings, icon: Icons.star_outline_rounded)
            else if (state.hasMore)
              Center(
                child: TextButton(onPressed: controller.loadMore, child: Text(strings.loadMore)),
              ),
          ],
        ),
      ),
    );
  }
}
