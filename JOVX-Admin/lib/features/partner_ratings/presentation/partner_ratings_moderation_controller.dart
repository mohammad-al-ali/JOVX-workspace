import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/partner_ratings.dart';
import '../partner_ratings_providers.dart';
import 'ratings_action_result.dart';

final class PartnerRatingsModerationState {
  const PartnerRatingsModerationState({
    this.ratings = const [],
    this.filter,
    this.loading = true,
    this.loadingMore = false,
    this.total = 0,
    this.loadFailure,
    this.failedLoadingMore = false,
    this.busyIds = const {},
  });

  final List<PartnerRating> ratings;

  /// `null` shows every status.
  final PartnerRatingStatus? filter;

  /// The first page is being fetched.
  final bool loading;
  final bool loadingMore;

  /// How many ratings match the filter on the server.
  final int total;

  /// The server has ratings that are not shown yet.
  bool get hasMore => ratings.length < total;

  /// Why the last fetch failed. Ratings already shown stay on screen.
  final PartnerRatingsFailureKind? loadFailure;

  /// The fetch that failed was a next page, not the first one: that is what a retry repeats.
  final bool failedLoadingMore;

  /// Ratings with a hide or restore on its way to the server.
  final Set<String> busyIds;

  bool isBusy(String id) => busyIds.contains(id);

  /// A copy that keeps the failure on screen unless [clearFailure] or a new [loadFailure] is given.
  PartnerRatingsModerationState _copy({
    List<PartnerRating>? ratings,
    bool? loading,
    bool? loadingMore,
    int? total,
    PartnerRatingsFailureKind? loadFailure,
    bool failedLoadingMore = false,
    bool clearFailure = false,
    Set<String>? busyIds,
  }) {
    final replaceFailure = clearFailure || loadFailure != null;
    return PartnerRatingsModerationState(
      ratings: ratings ?? this.ratings,
      filter: filter,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      total: total ?? this.total,
      loadFailure: replaceFailure ? loadFailure : this.loadFailure,
      failedLoadingMore: replaceFailure ? failedLoadingMore : this.failedLoadingMore,
      busyIds: busyIds ?? this.busyIds,
    );
  }
}

/// One controller per moderation list. The argument is the partner the list is fixed to,
/// or `null` for the ratings of every partner.
final partnerRatingsModerationControllerProvider = NotifierProvider.autoDispose
    .family<PartnerRatingsModerationController, PartnerRatingsModerationState, String?>(
  PartnerRatingsModerationController.new,
);

class PartnerRatingsModerationController extends Notifier<PartnerRatingsModerationState> {
  PartnerRatingsModerationController(this.partnerId);

  static const pageSize = 30;

  final String? partnerId;

  /// Bumped whenever a fetch on its way no longer fits the list, so its answer is dropped.
  int _generation = 0;

  @override
  PartnerRatingsModerationState build() {
    Future.microtask(() {
      if (ref.mounted) refresh();
    });
    return const PartnerRatingsModerationState();
  }

  /// Fetches the first page again with the current filter.
  Future<void> refresh() => _reload(state.filter);

  /// Repeats the fetch that failed: the next page when that one failed, otherwise the first page.
  Future<void> retry() => state.failedLoadingMore ? loadMore() : refresh();

  /// Shows only [filter] (`null` for all) from the first page.
  Future<void> setFilter(PartnerRatingStatus? filter) async {
    if (filter == state.filter && !state.loading && state.loadFailure == null) return;
    await _reload(filter);
  }

  Future<void> _reload(PartnerRatingStatus? filter) async {
    final repository = ref.read(adminPartnerRatingsRepositoryProvider);
    final generation = ++_generation;
    state = PartnerRatingsModerationState(
      ratings: filter == state.filter ? state.ratings : const [],
      filter: filter,
      total: filter == state.filter ? state.total : 0,
      busyIds: state.busyIds,
    );
    try {
      final page = await repository.listRatings(partnerId: partnerId, status: filter, offset: 0, limit: pageSize);
      if (!ref.mounted || generation != _generation) return;
      state = PartnerRatingsModerationState(
        ratings: page.items,
        filter: filter,
        loading: false,
        total: page.total,
        busyIds: state.busyIds,
      );
    } on Object catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = state._copy(loading: false, loadFailure: _kind(error));
    }
  }

  /// Appends the next page. Ignored while a page is on its way or when there is none.
  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    final repository = ref.read(adminPartnerRatingsRepositoryProvider);
    final generation = _generation;
    state = state._copy(loadingMore: true, clearFailure: true);
    try {
      final page = await repository.listRatings(
        partnerId: partnerId,
        status: state.filter,
        offset: state.ratings.length,
        limit: pageSize,
      );
      if (!ref.mounted || generation != _generation) return;
      // The list may have shifted on the server between pages: never show a rating twice.
      final known = {for (final rating in state.ratings) rating.id};
      final ratings = [...state.ratings, ...page.items.where((rating) => !known.contains(rating.id))];
      state = state._copy(
        ratings: ratings,
        loadingMore: false,
        // A page with nothing new is the end, whatever the count says.
        total: ratings.length == state.ratings.length ? ratings.length : page.total,
      );
    } on Object catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = state._copy(loadingMore: false, loadFailure: _kind(error), failedLoadingMore: true);
    }
  }

  /// Hides a rating. An empty [reason] is refused here without asking the server, which requires it too.
  Future<RatingsActionResult> hide(String id, String reason) async {
    final text = reason.trim();
    if (text.isEmpty) return const RatingsActionResult.failed(PartnerRatingsFailureKind.reasonRequired);
    return _moderate(id, (repository) => repository.hideRating(id, reason: text));
  }

  /// Makes a hidden rating public again.
  Future<RatingsActionResult> restore(String id) => _moderate(id, (repository) => repository.restoreRating(id));

  /// Sends one change and puts the rating the server answered in place of the old row.
  Future<RatingsActionResult> _moderate(
    String id,
    Future<PartnerRating> Function(AdminPartnerRatingsRepository repository) send,
  ) async {
    if (state.isBusy(id)) return RatingsActionResult.notSent;
    final repository = ref.read(adminPartnerRatingsRepositoryProvider);
    state = state._copy(busyIds: {...state.busyIds, id});
    final PartnerRating updated;
    try {
      updated = await send(repository);
    } on Object catch (error) {
      if (ref.mounted) state = state._copy(busyIds: {...state.busyIds}..remove(id));
      return RatingsActionResult.failed(_kind(error));
    }
    if (!ref.mounted) return RatingsActionResult.done;
    final filter = state.filter;
    final stays = filter == null || updated.status == filter;
    final removed = !stays && state.ratings.any((rating) => rating.id == id);
    // A next page asked for before the row left the list starts one rating too far.
    final restartPage = removed && state.loadingMore;
    if (restartPage) _generation++;
    state = state._copy(
      busyIds: {...state.busyIds}..remove(id),
      loadingMore: restartPage ? false : null,
      // A rating that left the filtered status no longer belongs to this list.
      total: removed ? state.total - 1 : null,
      ratings: [
        for (final rating in state.ratings)
          if (rating.id != id) rating else if (stays) updated,
      ],
    );
    if (restartPage) unawaited(loadMore());
    return RatingsActionResult.done;
  }

  static PartnerRatingsFailureKind _kind(Object error) =>
      error is PartnerRatingsFailure ? error.kind : PartnerRatingsFailureKind.unknown;
}
