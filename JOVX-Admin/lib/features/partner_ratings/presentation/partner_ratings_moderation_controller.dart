import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/partner_ratings.dart';
import '../partner_ratings_providers.dart';

final class PartnerRatingsModerationState {
  const PartnerRatingsModerationState({
    this.ratings = const [],
    this.filter,
    this.loading = true,
    this.loadingMore = false,
    this.total = 0,
    this.loadFailure,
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

  /// Why the last page could not be fetched. Ratings already shown stay on screen.
  final PartnerRatingsFailureKind? loadFailure;

  /// Ratings with a hide or restore on its way to the server.
  final Set<String> busyIds;

  bool isBusy(String id) => busyIds.contains(id);

  PartnerRatingsModerationState _copy({
    List<PartnerRating>? ratings,
    bool? loading,
    bool? loadingMore,
    int? total,
    PartnerRatingsFailureKind? loadFailure,
    Set<String>? busyIds,
  }) =>
      PartnerRatingsModerationState(
        ratings: ratings ?? this.ratings,
        filter: filter,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        total: total ?? this.total,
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
      total: filter == state.filter ? state.total : 0,
      busyIds: state.busyIds,
    );
    try {
      final page = await _repository.listRatings(partnerId: partnerId, status: filter, offset: 0, limit: pageSize);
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
      final ratings = [...state.ratings, ...page.items.where((rating) => !known.contains(rating.id))];
      state = state._copy(
        ratings: ratings,
        loadingMore: false,
        // A page with nothing new is the end, whatever the count says.
        total: ratings.length == state.ratings.length ? ratings.length : page.total,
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
    return _moderate(id, (repository) => repository.hideRating(id, reason: text));
  }

  /// Makes a hidden rating public again. Returns `null` on success.
  Future<PartnerRatingsFailureKind?> restore(String id) =>
      _moderate(id, (repository) => repository.restoreRating(id));

  /// Sends one change and puts the rating the server answered in place of the old row.
  Future<PartnerRatingsFailureKind?> _moderate(
    String id,
    Future<PartnerRating> Function(AdminPartnerRatingsRepository repository) send,
  ) async {
    if (state.isBusy(id)) return null;
    state = state._copy(busyIds: {...state.busyIds, id}, loadFailure: state.loadFailure);
    PartnerRating? updated;
    PartnerRatingsFailureKind? failure;
    try {
      updated = await send(_repository);
    } on Object catch (error) {
      failure = _kind(error);
    }
    if (!ref.mounted) return failure;
    final busyIds = {...state.busyIds}..remove(id);
    if (updated == null) {
      state = state._copy(busyIds: busyIds, loadFailure: state.loadFailure);
      return failure;
    }
    final filter = state.filter;
    final stays = filter == null || updated.status == filter;
    final shown = state.ratings.any((rating) => rating.id == id);
    state = state._copy(
      busyIds: busyIds,
      loadFailure: state.loadFailure,
      // A rating that left the filtered status no longer belongs to this list.
      total: stays || !shown ? state.total : state.total - 1,
      ratings: [
        for (final rating in state.ratings)
          if (rating.id != id) rating else if (stays) updated,
      ],
    );
    return null;
  }

  static PartnerRatingsFailureKind _kind(Object error) =>
      error is PartnerRatingsFailure ? error.kind : PartnerRatingsFailureKind.unknown;
}
