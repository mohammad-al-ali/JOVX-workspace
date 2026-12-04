import 'dart:async';

import 'package:jovx_admin_flutter/features/partner_ratings/domain/partner_ratings.dart';

/// An in-memory [AdminPartnerRatingsRepository] that behaves like the planned server.
class FakePartnerRatingsRepository implements AdminPartnerRatingsRepository {
  List<PartnerRating> ratings = [];
  List<RatingReason> reasons = [];

  /// Thrown by the next call of that kind, then cleared.
  PartnerRatingsFailure? listFailure;
  PartnerRatingsFailure? hideFailure;
  PartnerRatingsFailure? restoreFailure;
  PartnerRatingsFailure? reasonWriteFailure;

  /// Completes the next `listRatings` only when completed.
  Completer<void>? holdList;

  /// Every call, in order, as short text.
  final calls = <String>[];

  PartnerRatingsFailure? _take(PartnerRatingsFailure? failure, void Function() clear) {
    clear();
    return failure;
  }

  @override
  Future<List<PartnerRating>> listRatings({
    String? partnerId,
    PartnerRatingStatus? status,
    required int offset,
    required int limit,
  }) async {
    calls.add('list partner=$partnerId status=${status?.name} offset=$offset limit=$limit');
    final hold = holdList;
    holdList = null;
    final failure = _take(listFailure, () => listFailure = null);
    final matching = ratings
        .where((rating) => partnerId == null || rating.partnerId == partnerId)
        .where((rating) => status == null || rating.status == status)
        .toList();
    await hold?.future;
    if (failure != null) throw failure;
    return matching.skip(offset).take(limit).toList();
  }

  @override
  Future<void> hideRating(String id, {required String reason}) async {
    calls.add('hide $id "$reason"');
    final failure = _take(hideFailure, () => hideFailure = null);
    if (failure != null) throw failure;
    final index = ratings.indexWhere((rating) => rating.id == id);
    if (index < 0) throw const PartnerRatingsFailure(PartnerRatingsFailureKind.ratingNotFound);
    ratings[index] = ratings[index].hiddenWith(reason, DateTime.utc(2026, 12, 4));
  }

  @override
  Future<void> restoreRating(String id) async {
    calls.add('restore $id');
    final failure = _take(restoreFailure, () => restoreFailure = null);
    if (failure != null) throw failure;
    final index = ratings.indexWhere((rating) => rating.id == id);
    if (index < 0) throw const PartnerRatingsFailure(PartnerRatingsFailureKind.ratingNotFound);
    ratings[index] = ratings[index].restored(DateTime.utc(2026, 12, 4));
  }

  @override
  Future<List<RatingReason>> listReasons() async {
    calls.add('reasons');
    final failure = _take(listFailure, () => listFailure = null);
    if (failure != null) throw failure;
    return List.of(reasons);
  }

  @override
  Future<void> createReason({required String label}) async {
    calls.add('create "$label"');
    final failure = _take(reasonWriteFailure, () => reasonWriteFailure = null);
    if (failure != null) throw failure;
    final last = reasons.fold<int>(0, (max, reason) => reason.sortOrder > max ? reason.sortOrder : max);
    reasons.add(RatingReason(id: 'r${reasons.length + 1}', label: label, active: true, sortOrder: last + 1));
  }

  @override
  Future<void> updateReason(String id, {required String label, required bool active, required int sortOrder}) async {
    calls.add('update $id "$label" active=$active order=$sortOrder');
    final failure = _take(reasonWriteFailure, () => reasonWriteFailure = null);
    if (failure != null) throw failure;
    final index = reasons.indexWhere((reason) => reason.id == id);
    if (index < 0) throw const PartnerRatingsFailure(PartnerRatingsFailureKind.unknownReason);
    reasons[index] = RatingReason(id: id, label: label, active: active, sortOrder: sortOrder);
  }

  /// Calls that changed something on the server.
  List<String> get writes => calls.where((call) => !call.startsWith('list') && call != 'reasons').toList();
}

PartnerRating fakeRating(
  int number, {
  String partnerId = 'p1',
  int stars = 5,
  String? reasonLabel,
  bool hidden = false,
}) =>
    PartnerRating(
      id: 'rating-$number',
      partnerId: partnerId,
      partnerName: 'Partner $partnerId',
      memberName: 'Member $number',
      stars: stars,
      reasonLabel: reasonLabel,
      status: hidden ? PartnerRatingStatus.hidden : PartnerRatingStatus.visible,
      hiddenReason: hidden ? 'spam' : null,
      hiddenAt: hidden ? DateTime.utc(2026, 12, 2) : null,
      createdAt: DateTime.utc(2026, 12, 1),
      updatedAt: DateTime.utc(2026, 12, 1),
    );

RatingReason fakeReason(String id, String label, int sortOrder, {bool active = true}) =>
    RatingReason(id: id, label: label, active: active, sortOrder: sortOrder);
