import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_ratings/domain/partner_ratings.dart';
import 'package:jovx_admin_flutter/features/partner_ratings/partner_ratings_providers.dart';
import 'package:jovx_admin_flutter/features/partner_ratings/presentation/partner_ratings_moderation_controller.dart';

import 'partner_ratings_fakes.dart';

void main() {
  late FakePartnerRatingsRepository repository;
  late ProviderContainer container;

  const pageSize = PartnerRatingsModerationController.pageSize;

  /// Starts the list for [partnerId] and waits for its first page.
  Future<void> open([String? partnerId]) async {
    container.listen(partnerRatingsModerationControllerProvider(partnerId), (_, _) {});
    await Future<void>.delayed(Duration.zero);
  }

  PartnerRatingsModerationController controller([String? partnerId]) =>
      container.read(partnerRatingsModerationControllerProvider(partnerId).notifier);
  PartnerRatingsModerationState state([String? partnerId]) =>
      container.read(partnerRatingsModerationControllerProvider(partnerId));
  List<String> ids([String? partnerId]) => [for (final rating in state(partnerId).ratings) rating.id];

  setUp(() {
    repository = FakePartnerRatingsRepository();
    container = ProviderContainer(overrides: [adminPartnerRatingsRepositoryProvider.overrideWithValue(repository)]);
  });
  tearDown(() => container.dispose());

  test('opening loads the first page of every status', () async {
    repository.ratings = [fakeRating(1), fakeRating(2, hidden: true)];
    container.listen(partnerRatingsModerationControllerProvider(null), (_, _) {});
    expect(state().loading, isTrue);

    await Future<void>.delayed(Duration.zero);
    expect(state().loading, isFalse);
    expect(ids(), ['rating-1', 'rating-2']);
    expect(state().hasMore, isFalse);
    expect(repository.calls, ['list partner=null status=null offset=0 limit=$pageSize']);
  });

  test('a list opened for a partner only ever asks for that partner', () async {
    repository.ratings = [fakeRating(1), fakeRating(2, partnerId: 'p2'), fakeRating(3, partnerId: 'p2', hidden: true)];
    await open('p2');
    expect(ids('p2'), ['rating-2', 'rating-3']);

    await controller('p2').setFilter(PartnerRatingStatus.hidden);
    expect(ids('p2'), ['rating-3']);
    expect(repository.calls.every((call) => call.contains('partner=p2')), isTrue);
  });

  test('the status filter reloads from the first page', () async {
    repository.ratings = [fakeRating(1), fakeRating(2, hidden: true), fakeRating(3)];
    await open();

    await controller().setFilter(PartnerRatingStatus.hidden);
    expect(state().filter, PartnerRatingStatus.hidden);
    expect(ids(), ['rating-2']);

    await controller().setFilter(PartnerRatingStatus.visible);
    expect(ids(), ['rating-1', 'rating-3']);

    await controller().setFilter(null);
    expect(ids().length, 3);
    expect(repository.calls.last, 'list partner=null status=null offset=0 limit=$pageSize');

    await controller().setFilter(null);
    expect(repository.calls.length, 4, reason: 'choosing the filter already shown asks nothing');
  });

  test('the answer to an older filter never replaces the newer one', () async {
    repository.ratings = [fakeRating(1), fakeRating(2, hidden: true)];
    await open();

    final slow = repository.holdList = Completer<void>();
    final hidden = controller().setFilter(PartnerRatingStatus.hidden);
    await controller().setFilter(PartnerRatingStatus.visible);
    slow.complete();
    await hidden;

    expect(state().filter, PartnerRatingStatus.visible);
    expect(ids(), ['rating-1']);
  });

  test('pages are appended by offset until the total is shown', () async {
    repository.ratings = [for (var number = 1; number <= pageSize * 2 + 5; number++) fakeRating(number)];
    await open();
    expect(ids().length, pageSize);
    expect(state().hasMore, isTrue);

    await controller().loadMore();
    expect(ids().length, pageSize * 2);
    expect(state().hasMore, isTrue);
    expect(repository.calls.last, 'list partner=null status=null offset=$pageSize limit=$pageSize');

    await controller().loadMore();
    expect(ids().length, pageSize * 2 + 5);
    expect(ids().toSet().length, ids().length);
    expect(state().hasMore, isFalse);

    await controller().loadMore();
    expect(repository.calls.length, 3, reason: 'nothing is asked after the last page');
  });

  test('a second loadMore while one is running is ignored, and a repeated rating is shown once', () async {
    repository.ratings = [for (var number = 1; number <= pageSize + 3; number++) fakeRating(number)];
    await open();

    repository.holdList = Completer<void>();
    final hold = repository.holdList!;
    final running = controller().loadMore();
    expect(state().loadingMore, isTrue);
    await controller().loadMore();
    expect(repository.calls.length, 2);
    hold.complete();
    await running;
    expect(ids().length, pageSize + 3);

    // A new rating pushed the list down by one: the next page starts with one already shown.
    repository.ratings = [fakeRating(0), for (var number = 1; number <= pageSize * 2 + 3; number++) fakeRating(number)];
    await controller().refresh();
    repository.ratings.insert(0, fakeRating(-1));
    await controller().loadMore();
    expect(ids().toSet().length, ids().length);
  });

  test('the total decides whether more is offered, also when the last page is exactly full', () async {
    repository.ratings = [for (var number = 1; number <= pageSize; number++) fakeRating(number)];
    await open();
    expect(state().total, pageSize);
    expect(state().hasMore, isFalse);

    await controller().loadMore();
    expect(repository.calls.length, 1);
  });

  test('a failed first page shows the reason and refresh recovers', () async {
    repository.ratings = [fakeRating(1)];
    repository.listFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.network);
    await open();
    expect(state().loading, isFalse);
    expect(state().loadFailure, PartnerRatingsFailureKind.network);
    expect(ids(), isEmpty);

    await controller().refresh();
    expect(state().loadFailure, isNull);
    expect(ids(), ['rating-1']);
  });

  test('a failed next page keeps what is shown and can be retried', () async {
    repository.ratings = [for (var number = 1; number <= pageSize + 1; number++) fakeRating(number)];
    await open();

    repository.listFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.forbidden);
    await controller().loadMore();
    expect(state().loadFailure, PartnerRatingsFailureKind.forbidden);
    expect(ids().length, pageSize);
    expect(state().hasMore, isTrue);

    await controller().loadMore();
    expect(state().loadFailure, isNull);
    expect(ids().length, pageSize + 1);
  });

  test('hide requires a written reason and does not ask the server without one', () async {
    repository.ratings = [fakeRating(1)];
    await open();

    expect((await controller().hide('rating-1', '')).failure, PartnerRatingsFailureKind.reasonRequired);
    expect((await controller().hide('rating-1', '   \n')).failure, PartnerRatingsFailureKind.reasonRequired);
    expect(repository.writes, isEmpty);
    expect(state().ratings.single.isHidden, isFalse);
  });

  test('hide sends the trimmed reason and marks the rating hidden in place', () async {
    repository.ratings = [fakeRating(1), fakeRating(2)];
    await open();

    expect((await controller().hide('rating-2', '  offensive  ')).failure, isNull);
    expect(repository.writes, ['hide rating-2 "offensive"']);
    expect(ids(), ['rating-1', 'rating-2']);
    final hidden = state().ratings.last;
    expect(hidden.status, PartnerRatingStatus.hidden);
    expect(hidden.hiddenReason, 'offensive');
    expect(hidden.hiddenAt, FakePartnerRatingsRepository.serverNow, reason: 'the server answer replaces the row');
    expect(hidden.updatedAt, FakePartnerRatingsRepository.serverNow);
    expect(state().busyIds, isEmpty);
  });

  test('a rating that leaves the filtered status leaves the list', () async {
    repository.ratings = [fakeRating(1), fakeRating(2), fakeRating(3, hidden: true)];
    await open();
    await controller().setFilter(PartnerRatingStatus.visible);

    await controller().hide('rating-1', 'spam');
    expect(ids(), ['rating-2']);
    expect(state().total, 1);
    expect(state().hasMore, isFalse);

    await controller().setFilter(PartnerRatingStatus.hidden);
    expect(ids(), ['rating-1', 'rating-3']);
    await controller().restore('rating-3');
    expect(ids(), ['rating-1']);
  });

  test('a failed hide reports the server reason and changes nothing', () async {
    repository.ratings = [fakeRating(1)];
    await open();

    repository.hideFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.forbidden);
    expect((await controller().hide('rating-1', 'spam')).failure, PartnerRatingsFailureKind.forbidden);
    expect(state().ratings.single.isHidden, isFalse);
    expect(state().busyIds, isEmpty);

    repository.hideFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.ratingNotFound);
    expect((await controller().hide('rating-1', 'spam')).failure, PartnerRatingsFailureKind.ratingNotFound);
  });

  test('restore makes a hidden rating visible and clears the hide reason', () async {
    repository.ratings = [fakeRating(1, hidden: true)];
    await open();

    expect((await controller().restore('rating-1')).failure, isNull);
    expect(repository.writes, ['restore rating-1']);
    final restored = state().ratings.single;
    expect(restored.status, PartnerRatingStatus.visible);
    expect(restored.hiddenReason, isNull);
    expect(restored.hiddenAt, isNull);
  });

  test('a failed restore reports the reason and keeps the rating hidden', () async {
    repository.ratings = [fakeRating(1, hidden: true)];
    await open();

    repository.restoreFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.conflict);
    expect((await controller().restore('rating-1')).failure, PartnerRatingsFailureKind.conflict);
    expect(state().ratings.single.isHidden, isTrue);
    expect(state().busyIds, isEmpty);
  });

  test('server error codes map to failure kinds', () {
    PartnerRatingsFailureKind kind(String code, [int status = 400]) =>
        PartnerRatingsFailure.fromCode(code, status: status).kind;

    expect(kind('RATING_NOT_FOUND', 404), PartnerRatingsFailureKind.ratingNotFound);
    expect(kind('REASON_REQUIRED'), PartnerRatingsFailureKind.reasonRequired);
    expect(kind('UNKNOWN_REASON', 404), PartnerRatingsFailureKind.unknownReason);
    expect(kind('INVALID_REQUEST'), PartnerRatingsFailureKind.invalid);
    expect(kind('INVALID_QUERY'), PartnerRatingsFailureKind.invalid);
    expect(kind('REASON_NOT_FOUND', 404), PartnerRatingsFailureKind.reasonNotFound);
    expect(kind('REASON_LABEL_TAKEN', 409), PartnerRatingsFailureKind.reasonLabelTaken);
    expect(kind('FORBIDDEN', 403), PartnerRatingsFailureKind.forbidden);
    expect(kind('CONFLICT', 409), PartnerRatingsFailureKind.conflict);
    expect(kind('NETWORK_TIMEOUT', 0), PartnerRatingsFailureKind.network);
    expect(kind('HTTP_401', 401), PartnerRatingsFailureKind.unauthenticated);
    expect(kind('SOMETHING_NEW', 403), PartnerRatingsFailureKind.forbidden);
    expect(kind('SOMETHING_NEW', 500), PartnerRatingsFailureKind.unknown);
  });

  test('retry repeats the fetch that failed: the first page after a failed refresh', () async {
    repository.ratings = [for (var number = 1; number <= pageSize + 5; number++) fakeRating(number)];
    await open();
    expect(state().hasMore, isTrue);

    repository.listFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.network);
    await controller().refresh();
    expect(state().loadFailure, PartnerRatingsFailureKind.network);
    expect(state().failedLoadingMore, isFalse);
    expect(ids().length, pageSize, reason: 'the rows stay on screen');

    repository.ratings.insert(0, fakeRating(0));
    await controller().retry();
    expect(repository.calls.last, 'list partner=null status=null offset=0 limit=$pageSize');
    expect(state().loadFailure, isNull);
    expect(ids().first, 'rating-0', reason: 'the first page was fetched again');
  });

  test('retry after a failed refresh works when everything was already shown', () async {
    repository.ratings = [fakeRating(1)];
    await open();
    expect(state().hasMore, isFalse);

    repository.listFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.network);
    await controller().refresh();
    expect(state().loadFailure, PartnerRatingsFailureKind.network);

    await controller().retry();
    expect(repository.calls.length, 3, reason: 'the retry really asks the server');
    expect(state().loadFailure, isNull);
  });

  test('retry repeats the next page after a failed load more', () async {
    repository.ratings = [for (var number = 1; number <= pageSize + 5; number++) fakeRating(number)];
    await open();

    repository.listFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.network);
    await controller().loadMore();
    expect(state().failedLoadingMore, isTrue);

    await controller().retry();
    expect(repository.calls.last, 'list partner=null status=null offset=$pageSize limit=$pageSize');
    expect(ids().length, pageSize + 5);
    expect(state().failedLoadingMore, isFalse);
  });

  test('a second hide of a rating whose change is on its way is ignored, not a success', () async {
    repository.ratings = [fakeRating(1)];
    await open();

    final first = controller().hide('rating-1', 'spam');
    final second = await controller().hide('rating-1', 'again');
    expect(second.ignored, isTrue);
    expect(second.succeeded, isFalse);

    expect((await first).succeeded, isTrue);
    expect(repository.writes, ['hide rating-1 "spam"']);
  });

  test('a row that leaves the list while the next page is on its way does not make a rating skipped', () async {
    repository.ratings = [for (var number = 1; number <= pageSize + 5; number++) fakeRating(number)];
    await open();
    await controller().setFilter(PartnerRatingStatus.visible);

    // The next page was asked from offset 30; the server answers after it has hidden rating-1,
    // when its visible list starts one earlier.
    final hold = repository.holdList = Completer<void>();
    final page = controller().loadMore();
    expect(state().loadingMore, isTrue);
    expect((await controller().hide('rating-1', 'spam')).succeeded, isTrue);
    hold.complete();
    await page;
    await Future<void>.delayed(Duration.zero);

    expect(ids(), [for (var number = 2; number <= pageSize + 5; number++) 'rating-$number']);
    expect(state().loadingMore, isFalse);
    expect(state().hasMore, isFalse);
  });
}
