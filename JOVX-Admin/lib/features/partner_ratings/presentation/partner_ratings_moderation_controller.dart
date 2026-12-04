import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/partner_ratings.dart';
import '../partner_ratings_providers.dart';

final class PartnerRatingsModerationState {
  const PartnerRatingsModerationState({
    this.ratings = const [],
    this.filter,
    this.loading = true,
    this.loadingMore = false,
    this.hasMore = false,
    this.loadFailure,
    this.busyIds = const {},
  });

  final List<PartnerRating> ratings;

  /// `null` shows every status.
  final PartnerRatingStatus? filter;

  /// The first page is being fetched.
  final bool loading;
  final bool loadingMore;

  /// The last page came back full, so there may be another one.
  final bool hasMore;

  /// Why the last page could not be fetched. Ratings already shown stay on screen.
  final PartnerRatingsFailureKind? loadFailure;

  /// Ratings with a hide or restore on its way to the server.
  final Set<String> busyIds;

  bool isBusy(String id) => busyIds.contains(id);

  PartnerRatingsModerationState _copy({
    List<PartnerRating>? ratings,
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    PartnerRatingsFailureKind? loadFailure,
    Set<String>? busyIds,
  }) =>
      PartnerRatingsModerationState(
        ratings: ratings ?? this.ratings,
        filter: filter,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        hasMore: hasMore ?? this.hasMore,
        loadFailure: loadFailure,
        busyIds: busyIds ?? this.busyIds,
      );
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

  /// Bumped by every reload, so the answer to an older request is dropped.
  int _generation = 0;

  @override
  PartnerRatingsModerationState build() {
    Future.microtask(() {
      if (ref.mounted) refresh();
    });
    return const PartnerRatingsModerationState();
  }

  AdminPartnerRatingsRepository get _repository => ref.read(adminPartnerRatingsRepositoryProvider);

  /// Fetches the first page again with the current filter.
  Future<void> refresh() => _reload(state.filter);

  /// Shows only [filter] (`null` for all) from the first page.
  Future<void> setFilter(PartnerRatingStatus? filter) async {
    if (filter == state.filter && !state.loading && state.loadFailure == null) return;
    await _reload(filter);
  }

  Future<void> _reload(PartnerRatingStatus? filter) async {
    final generation = ++_generation;
    state = PartnerRatingsModerationState(
      ratings: filter == state.filter ? state.ratings : const [],
      filter: filter,
      busyIds: state.busyIds,
    );
    try {
      final page = await _repository.listRatings(partnerId: partnerId, status: filter, offset: 0, limit: pageSize);
      if (!ref.mounted || generation != _generation) return;
      state = PartnerRatingsModerationState(
        ratings: page,
        filter: filter,
        loading: false,
        hasMore: page.length >= pageSize,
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
    final generation = _generation;
    state = state._copy(loadingMore: true);
    try {
      final page = await _repository.listRatings(
        partnerId: partnerId,
        status: state.filter,
        offset: state.ratings.length,
        limit: pageSize,
      );
      if (!ref.mounted || generation != _generation) return;
      // The list may have shifted on the server between pages: never show a rating twice.
      final known = {for (final rating in state.ratings) rating.id};
      state = state._copy(
        ratings: [...state.ratings, ...page.where((rating) => !known.contains(rating.id))],
        loadingMore: false,
        hasMore: page.length >= pageSize,
      );
    } on Object catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = state._copy(loadingMore: false, loadFailure: _kind(error));
    }
  }

  /// Hides a rating. Returns `null` on success, otherwise why it was not hidden.
  /// An empty [reason] is refused here without asking the server, which requires it too.
  Future<PartnerRatingsFailureKind?> hide(String id, String reason) {
    final text = reason.trim();
    if (text.isEmpty) return Future.value(PartnerRatingsFailureKind.reasonRequired);
    return _moderate(
      id,
      (repository) => repository.hideRating(id, reason: text),
      (rating, now) => rating.hiddenWith(text, now),
    );
  }

  /// Makes a hidden rating public again. Returns `null` on success.
  Future<PartnerRatingsFailureKind?> restore(String id) => _moderate(
        id,
        (repository) => repository.restoreRating(id),
        (rating, now) => rating.restored(now),
      );

  Future<PartnerRatingsFailureKind?> _moderate(
    String id,
    Future<void> Function(AdminPartnerRatingsRepository repository) send,
    PartnerRating Function(PartnerRating rating, DateTime now) apply,
  ) async {
    if (state.isBusy(id)) return null;
    state = state._copy(busyIds: {...state.busyIds, id}, loadFailure: state.loadFailure);
    PartnerRatingsFailureKind? failure;
    try {
      await send(_repository);
    } on Object catch (error) {
      failure = _kind(error);
    }
    if (!ref.mounted) return failure;
    final filter = state.filter;
    state = state._copy(
      busyIds: {...state.busyIds}..remove(id),
      loadFailure: state.loadFailure,
      ratings: failure != null
          ? null
          : [
              for (final rating in state.ratings)
                if (rating.id != id)
                  rating
                else if (filter == null || apply(rating, DateTime.now()).status == filter)
                  apply(rating, DateTime.now()),
              // Otherwise it no longer belongs to the filtered list.
            ],
    );
    return failure;
  }

  static PartnerRatingsFailureKind _kind(Object error) =>
      error is PartnerRatingsFailure ? error.kind : PartnerRatingsFailureKind.unknown;
}
