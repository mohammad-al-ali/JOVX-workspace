import 'dart:async';

import 'package:jovx_admin_flutter/features/partner_ratings/domain/partner_ratings.dart';

/// An in-memory [AdminPartnerRatingsRepository] that behaves like the server.
class FakePartnerRatingsRepository implements AdminPartnerRatingsRepository {
  List<PartnerRating> ratings = [];
  List<RatingReason> reasons = [];

  /// Thrown by the next call of that kind, then cleared.
  PartnerRatingsFailure? listFailure;
  PartnerRatingsFailure? hideFailure;
  PartnerRatingsFailure? restoreFailure;
  PartnerRatingsFailure? reasonWriteFailure;

  /// The next `listRatings` reads the ratings and answers only once this is completed.
  Completer<void>? holdList;

  /// The next reason write answers only once this is completed (the change is already made).
  Completer<void>? holdReasonWrite;

  /// Every call, in order, as short text.
  final calls = <String>[];

  PartnerRatingsFailure? _take(PartnerRatingsFailure? failure, void Function() clear) {
    clear();
    return failure;
  }

  @override
  Future<PartnerRatingsPage> listRatings({
    String? partnerId,
    PartnerRatingStatus? status,
    required int offset,
    required int limit,
  }) async {
    calls.add('list partner=$partnerId status=${status?.name} offset=$offset limit=$limit');
    final hold = holdList;
    holdList = null;
    final failure = _take(listFailure, () => listFailure = null);
    await hold?.future;
    if (failure != null) throw failure;
    final matching = ratings
        .where((rating) => partnerId == null || rating.partnerId == partnerId)
        .where((rating) => status == null || rating.status == status)
        .toList();
    return PartnerRatingsPage(items: matching.skip(offset).take(limit).toList(), total: matching.length);
  }

  @override
  Future<PartnerRating> hideRating(String id, {required String reason}) async {
    calls.add('hide $id "$reason"');
    final failure = _take(hideFailure, () => hideFailure = null);
    if (failure != null) throw failure;
    final index = ratings.indexWhere((rating) => rating.id == id);
    if (index < 0) throw const PartnerRatingsFailure(PartnerRatingsFailureKind.ratingNotFound);
    return ratings[index] = _changed(ratings[index], hiddenReason: reason);
  }

  @override
  Future<PartnerRating> restoreRating(String id) async {
    calls.add('restore $id');
    final failure = _take(restoreFailure, () => restoreFailure = null);
    if (failure != null) throw failure;
    final index = ratings.indexWhere((rating) => rating.id == id);
    if (index < 0) throw const PartnerRatingsFailure(PartnerRatingsFailureKind.ratingNotFound);
    return ratings[index] = _changed(ratings[index]);
  }

  @override
  Future<List<RatingReason>> listReasons() async {
    calls.add('reasons');
    final failure = _take(listFailure, () => listFailure = null);
    if (failure != null) throw failure;
    return List.of(reasons);
  }

  Future<void> _reasonWrite() async {
    final failure = _take(reasonWriteFailure, () => reasonWriteFailure = null);
    if (failure != null) throw failure;
  }

  Future<T> _answer<T>(T value) async {
    final hold = holdReasonWrite;
    holdReasonWrite = null;
    await hold?.future;
    return value;
  }

  @override
  Future<RatingReason> createReason({required String label}) async {
    calls.add('create "$label"');
    await _reasonWrite();
    // A label already in the list adds nothing: that reason is answered as it is.
    for (final reason in reasons) {
      if (reason.label == label) return _answer(reason);
    }
    final last = reasons.fold<int>(0, (max, reason) => reason.sortOrder > max ? reason.sortOrder : max);
    final created = RatingReason(id: 'r${reasons.length + 1}', label: label, active: true, sortOrder: last + 1);
    reasons.add(created);
    return _answer(created);
  }

  @override
  Future<RatingReason> updateReason(
    String id, {
    required String label,
    required bool active,
    required int sortOrder,
  }) async {
    calls.add('update $id "$label" active=$active order=$sortOrder');
    await _reasonWrite();
    final index = reasons.indexWhere((reason) => reason.id == id);
    if (index < 0) throw const PartnerRatingsFailure(PartnerRatingsFailureKind.reasonNotFound);
    return _answer(reasons[index] = RatingReason(id: id, label: label, active: active, sortOrder: sortOrder));
  }

  @override
  Future<List<RatingReason>> reorderReasons(List<String> ids) async {
    calls.add('reorder ${ids.join(',')}');
    await _reasonWrite();
    final byId = {for (final reason in reasons) reason.id: reason};
    // Every reason exactly once, as the server demands.
    if (ids.length != reasons.length || ids.toSet().length != ids.length || !ids.every(byId.containsKey)) {
      throw const PartnerRatingsFailure(PartnerRatingsFailureKind.invalid);
    }
    reasons = [
      for (var index = 0; index < ids.length; index++)
        RatingReason(
          id: ids[index],
          label: byId[ids[index]]!.label,
          active: byId[ids[index]]!.active,
          sortOrder: (index + 1) * 10,
        ),
    ];
    return _answer(List.of(reasons));
  }

  /// The rating as the server answers it after a hide ([hiddenReason] given) or a restore.
  static PartnerRating _changed(PartnerRating rating, {String? hiddenReason}) => PartnerRating(
        id: rating.id,
        partnerId: rating.partnerId,
        partnerName: rating.partnerName,
        memberName: rating.memberName,
        stars: rating.stars,
        reasonLabel: rating.reasonLabel,
        status: hiddenReason == null ? PartnerRatingStatus.visible : PartnerRatingStatus.hidden,
        hiddenReason: hiddenReason,
        hiddenAt: hiddenReason == null ? null : serverNow,
        createdAt: rating.createdAt,
        updatedAt: serverNow,
      );

  /// The server's clock in these tests.
  static final serverNow = DateTime.utc(2026, 12, 4, 12);

  /// Calls that changed something on the server.
  List<String> get writes => calls.where((call) => !call.startsWith('list') && call != 'reasons').toList();
}

/// Midday UTC, so the local date shown is 1 December wherever the tests run (UTC-12 to UTC+11).
PartnerRating fakeRating(
  int number, {
  String partnerId = 'p1',
  int stars = 5,
  String? reasonLabel,
  bool hidden = false,
  bool named = true,
}) =>
    PartnerRating(
      id: 'rating-$number',
      partnerId: partnerId,
      partnerName: named ? 'Partner $partnerId' : null,
      memberName: named ? 'Member $number' : null,
      stars: stars,
      reasonLabel: reasonLabel,
      status: hidden ? PartnerRatingStatus.hidden : PartnerRatingStatus.visible,
      hiddenReason: hidden ? 'spam' : null,
      hiddenAt: hidden ? DateTime.utc(2026, 12, 2, 12) : null,
      createdAt: DateTime.utc(2026, 12, 1, 12),
      updatedAt: DateTime.utc(2026, 12, 1, 12),
    );

RatingReason fakeReason(String id, String label, int sortOrder, {bool active = true}) =>
    RatingReason(id: id, label: label, active: active, sortOrder: sortOrder);
