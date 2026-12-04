import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/partner_ratings.dart';
import '../partner_ratings_providers.dart';

final class RatingReasonsState {
  const RatingReasonsState({
    this.reasons = const [],
    this.loading = true,
    this.saving = false,
    this.loadFailure,
  });

  /// Ordered by `sortOrder`.
  final List<RatingReason> reasons;
  final bool loading;

  /// A change is on its way to the server; other changes wait.
  final bool saving;
  final PartnerRatingsFailureKind? loadFailure;
}

final ratingReasonsControllerProvider =
    NotifierProvider.autoDispose<RatingReasonsController, RatingReasonsState>(RatingReasonsController.new);

class RatingReasonsController extends Notifier<RatingReasonsState> {
  @override
  RatingReasonsState build() {
    Future.microtask(() {
      if (ref.mounted) refresh();
    });
    return const RatingReasonsState();
  }

  AdminPartnerRatingsRepository get _repository => ref.read(adminPartnerRatingsRepositoryProvider);

  Future<void> refresh() async {
    if (state.saving) return;
    state = RatingReasonsState(reasons: state.reasons);
    try {
      final reasons = await _fetch();
      if (ref.mounted) state = RatingReasonsState(reasons: reasons, loading: false);
    } on Object catch (error) {
      if (ref.mounted) state = RatingReasonsState(reasons: state.reasons, loading: false, loadFailure: _kind(error));
    }
  }

  /// Adds a reason at the end of the list. Returns `null` on success.
  Future<PartnerRatingsFailureKind?> create(String label) {
    final text = label.trim();
    if (text.isEmpty) return Future.value(PartnerRatingsFailureKind.invalid);
    return _save((repository) => repository.createReason(label: text));
  }

  /// Changes a reason's label. Returns `null` on success.
  Future<PartnerRatingsFailureKind?> rename(RatingReason reason, String label) {
    final text = label.trim();
    if (text.isEmpty) return Future.value(PartnerRatingsFailureKind.invalid);
    if (text == reason.label) return Future.value();
    return _save((repository) => _put(repository, reason, label: text));
  }

  /// Offers the reason to members or stops offering it. Returns `null` on success.
  Future<PartnerRatingsFailureKind?> setActive(RatingReason reason, bool active) {
    if (active == reason.active) return Future.value();
    return _save((repository) => _put(repository, reason, active: active));
  }

  /// Moves a reason one place up or down. Returns `null` on success, also at the edge of the list.
  Future<PartnerRatingsFailureKind?> move(RatingReason reason, {required bool up}) {
    final from = state.reasons.indexWhere((item) => item.id == reason.id);
    final to = up ? from - 1 : from + 1;
    if (from < 0 || to < 0 || to >= state.reasons.length) return Future.value();
    final reordered = [...state.reasons];
    reordered.insert(to, reordered.removeAt(from));
    return _save((repository) async {
      // Positions are renumbered 1..n; only the reasons whose number changes are sent.
      for (var index = 0; index < reordered.length; index++) {
        final item = reordered[index];
        if (item.sortOrder != index + 1) await _put(repository, item, sortOrder: index + 1);
      }
    });
  }

  static Future<void> _put(
    AdminPartnerRatingsRepository repository,
    RatingReason reason, {
    String? label,
    bool? active,
    int? sortOrder,
  }) =>
      repository.updateReason(
        reason.id,
        label: label ?? reason.label,
        active: active ?? reason.active,
        sortOrder: sortOrder ?? reason.sortOrder,
      );

  /// Sends one change, then shows what the server has now, whether it worked or not.
  Future<PartnerRatingsFailureKind?> _save(Future<void> Function(AdminPartnerRatingsRepository repository) send) async {
    if (state.saving || state.loading) return null;
    state = RatingReasonsState(reasons: state.reasons, loading: false, saving: true);
    PartnerRatingsFailureKind? failure;
    try {
      await send(_repository);
    } on Object catch (error) {
      failure = _kind(error);
    }
    var reasons = state.reasons;
    try {
      reasons = await _fetch();
    } on Object {
      // The list on screen stays; pull-to-refresh fetches it again.
    }
    if (ref.mounted) state = RatingReasonsState(reasons: reasons, loading: false);
    return failure;
  }

  Future<List<RatingReason>> _fetch() async {
    final reasons = [...await _repository.listReasons()];
    final position = {for (var index = 0; index < reasons.length; index++) reasons[index].id: index};
    // Equal numbers keep the server's order.
    reasons.sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      return byOrder != 0 ? byOrder : position[a.id]!.compareTo(position[b.id]!);
    });
    return reasons;
  }

  static PartnerRatingsFailureKind _kind(Object error) =>
      error is PartnerRatingsFailure ? error.kind : PartnerRatingsFailureKind.unknown;
}
