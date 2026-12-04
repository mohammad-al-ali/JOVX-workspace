import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/partner_ratings.dart';
import '../partner_ratings_providers.dart';
import 'ratings_action_result.dart';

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

  /// Why the list could not be fetched. The reasons on screen may be out of date until a retry works.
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

  Future<void> refresh() async {
    if (state.saving) return;
    final repository = ref.read(adminPartnerRatingsRepositoryProvider);
    state = RatingReasonsState(reasons: state.reasons);
    try {
      final reasons = _sorted(await repository.listReasons());
      if (ref.mounted) state = RatingReasonsState(reasons: reasons, loading: false);
    } on Object catch (error) {
      if (ref.mounted) state = RatingReasonsState(reasons: state.reasons, loading: false, loadFailure: _kind(error));
    }
  }

  /// Adds a reason at the end of the list. When the label is already in the list the server
  /// answers that reason unchanged, and the result says so instead of "done".
  Future<RatingsActionResult> create(String label) async {
    final text = label.trim();
    if (text.isEmpty) return const RatingsActionResult.failed(PartnerRatingsFailureKind.invalid);
    RatingReason? existing;
    final result = await _save((repository, current) async {
      final created = await repository.createReason(label: text);
      if (current.any((reason) => reason.id == created.id)) existing = created;
      return _with(current, created);
    });
    final known = existing;
    return result.succeeded && known != null ? RatingsActionResult.existed(known) : result;
  }

  /// Changes a reason's label.
  Future<RatingsActionResult> rename(RatingReason reason, String label) async {
    final text = label.trim();
    if (text.isEmpty) return const RatingsActionResult.failed(PartnerRatingsFailureKind.invalid);
    if (text == reason.label) return RatingsActionResult.notSent;
    return _save((repository, current) async => _with(current, await _put(repository, reason, label: text)));
  }

  /// Offers the reason to members or stops offering it.
  Future<RatingsActionResult> setActive(RatingReason reason, bool active) async {
    if (active == reason.active) return RatingsActionResult.notSent;
    return _save((repository, current) async => _with(current, await _put(repository, reason, active: active)));
  }

  /// Moves a reason one place up or down. At the edge of the list nothing happens.
  ///
  /// The server refuses an order that does not hold exactly its reasons, which is what happens when
  /// the list changed elsewhere; the fresh list is then shown and the failure is `reasonsChanged`.
  Future<RatingsActionResult> move(RatingReason reason, {required bool up}) async {
    final from = state.reasons.indexWhere((item) => item.id == reason.id);
    final to = up ? from - 1 : from + 1;
    if (from < 0 || to < 0 || to >= state.reasons.length) return RatingsActionResult.notSent;
    final reordered = [...state.reasons];
    reordered.insert(to, reordered.removeAt(from));
    final result = await _save((repository, _) => repository.reorderReasons([for (final item in reordered) item.id]));
    final stale = result.failure == PartnerRatingsFailureKind.invalid ||
        result.failure == PartnerRatingsFailureKind.reasonNotFound;
    // Only once the fresh list really is on screen.
    return stale && ref.mounted && state.loadFailure == null
        ? const RatingsActionResult.failed(PartnerRatingsFailureKind.reasonsChanged)
        : result;
  }

  static Future<RatingReason> _put(
    AdminPartnerRatingsRepository repository,
    RatingReason reason, {
    String? label,
    bool? active,
  }) =>
      repository.updateReason(
        reason.id,
        label: label ?? reason.label,
        active: active ?? reason.active,
        sortOrder: reason.sortOrder,
      );

  /// Sends one change and shows the reasons the server answered.
  ///
  /// A refused change fetches the list again, because the refusal may mean the list on screen is
  /// old; when that fetch fails too, `loadFailure` says the list may be out of date.
  Future<RatingsActionResult> _save(
    Future<List<RatingReason>> Function(AdminPartnerRatingsRepository repository, List<RatingReason> current) send,
  ) async {
    if (state.saving || state.loading) return RatingsActionResult.notSent;
    // Read before the first await: the screen may be gone when the server answers.
    final repository = ref.read(adminPartnerRatingsRepositoryProvider);
    final current = state.reasons;
    state = RatingReasonsState(reasons: current, loading: false, saving: true);
    try {
      final next = _sorted(await send(repository, current));
      if (ref.mounted) state = RatingReasonsState(reasons: next, loading: false);
      return RatingsActionResult.done;
    } on Object catch (error) {
      final result = RatingsActionResult.failed(_kind(error));
      if (!ref.mounted) return result;
      try {
        final fresh = _sorted(await repository.listReasons());
        if (ref.mounted) state = RatingReasonsState(reasons: fresh, loading: false);
      } on Object catch (refetchError) {
        if (ref.mounted) {
          state = RatingReasonsState(reasons: current, loading: false, loadFailure: _kind(refetchError));
        }
      }
      return result;
    }
  }

  /// [current] with [changed] in place of the reason of the same id, or added when it is new.
  static List<RatingReason> _with(List<RatingReason> current, RatingReason changed) => [
        for (final reason in current) reason.id == changed.id ? changed : reason,
        if (!current.any((reason) => reason.id == changed.id)) changed,
      ];

  /// By `sortOrder`; equal numbers keep the order they came in.
  static List<RatingReason> _sorted(List<RatingReason> reasons) {
    final position = {for (var index = 0; index < reasons.length; index++) reasons[index].id: index};
    return [...reasons]..sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        return byOrder != 0 ? byOrder : position[a.id]!.compareTo(position[b.id]!);
      });
  }

  static PartnerRatingsFailureKind _kind(Object error) =>
      error is PartnerRatingsFailure ? error.kind : PartnerRatingsFailureKind.unknown;
}
