import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/domain/partner_ratings_repository.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_ratings_controller.dart';

import 'fake_partner_ratings_repository.dart';

PartnerRatingsController _controller(FakePartnerRatingsRepository repository, {int pageSize = 20}) =>
    PartnerRatingsController(repository: repository, partnerId: 'p1', pageSize: pageSize);

void main() {
  test('the form rule mirrors the server: a reason is required for three stars or fewer', () {
    expect(
      [for (var stars = 0; stars <= 6; stars++) ratingNeedsReason(stars)],
      [false, true, true, true, false, false, false],
    );
    expect(ratingIsComplete(0, null), isFalse);
    expect(ratingIsComplete(3, null), isFalse);
    expect(ratingIsComplete(3, ''), isFalse);
    expect(ratingIsComplete(3, 'r-price'), isTrue);
    expect(ratingIsComplete(4, null), isTrue);
    expect(ratingIsComplete(5, 'r-price'), isTrue);
    expect(ratingIsComplete(6, null), isFalse);
  });

  test('load shows the totals, the first page and the own rating', () async {
    final repository = FakePartnerRatingsRepository(
      all: [ratingItem(1), ratingItem(2, stars: 2, reasonLabel: 'الخدمة ضعيفة')],
      mine: MyPartnerRating(stars: 5, updatedAt: ratedAt),
    );
    final controller = _controller(repository);
    var notified = 0;
    controller.addListener(() => notified++);

    final loading = controller.load();
    expect(controller.loading, isTrue);
    await loading;

    expect(controller.loading, isFalse);
    expect(controller.loaded, isTrue);
    expect(controller.loadFailed, isFalse);
    expect(controller.summary.count, 2);
    expect(controller.summary.average, 3.5);
    expect(controller.summary.countFor(5), 1);
    expect(controller.summary.countFor(4), 0);
    expect(controller.items.map((item) => item.memberName), ['عضو 1', 'عضو 2']);
    expect(controller.mine?.stars, 5);
    expect(controller.hasMore, isFalse);
    expect(repository.ratingCalls.single, (offset: 0, limit: 20));
    // Start, the own rating, the page.
    expect(notified, 3);
  });

  test('a partner nobody rated loads as empty, with no average', () async {
    final controller = _controller(FakePartnerRatingsRepository());
    await controller.load();

    expect(controller.loaded, isTrue);
    expect(controller.summary.count, 0);
    expect(controller.summary.average, isNull);
    expect(controller.items, isEmpty);
    expect(controller.mine, isNull);
  });

  test('a failed load is reported and a retry recovers', () async {
    final repository = FakePartnerRatingsRepository(all: [ratingItem(1)])
      ..ratingsFailure = JovxApiException('NETWORK_ERROR');
    final controller = _controller(repository);

    await controller.load();
    expect(controller.loadFailed, isTrue);
    expect(controller.loaded, isFalse);

    repository.ratingsFailure = null;
    await controller.load();
    expect(controller.loadFailed, isFalse);
    expect(controller.items, hasLength(1));
  });

  test('a failed reload keeps what is already shown', () async {
    final repository = FakePartnerRatingsRepository(all: [ratingItem(1)]);
    final controller = _controller(repository);
    await controller.load();

    repository.ratingsFailure = StateError('offline');
    await controller.load();

    expect(controller.loadFailed, isFalse);
    expect(controller.items, hasLength(1));
  });

  test('a guest sees the ratings without an own rating', () async {
    final controller = _controller(FakePartnerRatingsRepository(all: [ratingItem(1)], signedIn: false));
    await controller.load();

    expect(controller.loaded, isTrue);
    expect(controller.loadFailed, isFalse);
    expect(controller.mine, isNull);
    expect(controller.items, hasLength(1));
  });

  test('load more appends pages by offset until the count is reached', () async {
    final repository = FakePartnerRatingsRepository(all: [for (var i = 1; i <= 5; i++) ratingItem(i)]);
    final controller = _controller(repository, pageSize: 2);
    await controller.load();
    expect(controller.items, hasLength(2));
    expect(controller.hasMore, isTrue);

    await controller.loadMore();
    expect(controller.items, hasLength(4));
    expect(controller.hasMore, isTrue);

    await controller.loadMore();
    expect(controller.items.map((item) => item.memberName), [for (var i = 1; i <= 5; i++) 'عضو $i']);
    expect(controller.hasMore, isFalse);

    await controller.loadMore();
    expect(repository.ratingCalls, [(offset: 0, limit: 2), (offset: 2, limit: 2), (offset: 4, limit: 2)]);
  });

  test('load more runs once at a time and an empty page ends the list', () async {
    final repository = FakePartnerRatingsRepository(all: [ratingItem(1), ratingItem(2)])..countOverride = 9;
    final controller = _controller(repository, pageSize: 2);
    await controller.load();
    expect(controller.hasMore, isTrue);

    final first = controller.loadMore();
    final second = controller.loadMore();
    expect(controller.loadingMore, isTrue);
    await Future.wait([first, second]);

    expect(repository.ratingCalls, hasLength(2));
    expect(controller.loadingMore, isFalse);
    expect(controller.hasMore, isFalse);
    expect(controller.items, hasLength(2));
  });

  test('a failed load more keeps the list and can be tried again', () async {
    final repository = FakePartnerRatingsRepository(all: [for (var i = 1; i <= 3; i++) ratingItem(i)]);
    final controller = _controller(repository, pageSize: 2);
    await controller.load();

    repository.ratingsFailure = StateError('offline');
    await controller.loadMore();
    expect(controller.loadMoreFailed, isTrue);
    expect(controller.items, hasLength(2));
    expect(controller.hasMore, isTrue);

    repository.ratingsFailure = null;
    await controller.loadMore();
    expect(controller.loadMoreFailed, isFalse);
    expect(controller.items, hasLength(3));
  });

  test('reasons are read once and a failure can be retried', () async {
    final repository = FakePartnerRatingsRepository()..reasonsFailure = StateError('offline');
    final controller = _controller(repository);

    await controller.loadReasons();
    expect(controller.reasonsFailed, isTrue);
    expect(controller.reasons, isEmpty);

    repository.reasonsFailure = null;
    await controller.loadReasons();
    await controller.loadReasons();
    expect(controller.reasonsFailed, isFalse);
    expect(controller.reasons.map((reason) => reason.id), ['r-service', 'r-price']);
    expect(repository.reasonCalls, 2);
  });

  test('a saved rating becomes the own rating and the totals are read again', () async {
    final repository = FakePartnerRatingsRepository(all: [ratingItem(1)]);
    final controller = _controller(repository);
    await controller.load();

    final saved = await controller.submit(stars: 2, reasonId: 'r-price');
    await pumpEventQueue();

    expect(saved, isTrue);
    expect(controller.submitErrorCode, isNull);
    expect(controller.submitting, isFalse);
    expect(repository.saveCalls.single, (stars: 2, reasonId: 'r-price'));
    expect(controller.mine?.stars, 2);
    expect(controller.mine?.reasonLabel, 'الأسعار مرتفعة');
    expect(controller.summary.count, 2);
    expect(controller.summary.average, 3.5);
    expect(controller.items.first.stars, 2);
    expect(repository.ratingCalls.last, (offset: 0, limit: 20));
  });

  test('a reason is optional with four stars or more and is sent when chosen', () async {
    final repository = FakePartnerRatingsRepository();
    final controller = _controller(repository);

    expect(await controller.submit(stars: 4, reasonId: 'r-price'), isTrue);
    expect(controller.mine?.reasonLabel, 'الأسعار مرتفعة');
    expect(await controller.submit(stars: 5), isTrue);
    expect(await controller.submit(stars: 5, reasonId: ''), isTrue);
    expect(repository.saveCalls, [
      (stars: 4, reasonId: 'r-price'),
      (stars: 5, reasonId: null),
      (stars: 5, reasonId: null),
    ]);
  });

  test('a save that worked stays saved when the totals cannot be read again', () async {
    final repository = FakePartnerRatingsRepository(all: [ratingItem(1)]);
    final controller = _controller(repository);
    await controller.load();

    repository.ratingsFailure = StateError('offline');
    expect(await controller.submit(stars: 5), isTrue);
    expect(controller.mine?.stars, 5);
    expect(controller.items, hasLength(1));
    expect(controller.loadFailed, isFalse);
  });

  test('a second submit is ignored while the first is on its way', () async {
    final gate = Completer<void>();
    final repository = FakePartnerRatingsRepository()..saveGate = gate.future;
    final controller = _controller(repository);

    final first = controller.submit(stars: 5);
    expect(controller.submitting, isTrue);
    expect(await controller.submit(stars: 1, reasonId: 'r-price'), isFalse);
    gate.complete();

    expect(await first, isTrue);
    expect(repository.saveCalls.single, (stars: 5, reasonId: null));
    expect(controller.submitting, isFalse);
  });

  for (final code in const [
    'INVALID_STARS',
    'REASON_REQUIRED',
    'UNKNOWN_REASON',
    'PARTNER_NOT_FOUND',
    'PARTNER_NOT_ACTIVE',
    'RATING_NOT_FOUND',
    'INVALID_REQUEST',
    'AUTH_REQUIRED',
    'NETWORK_ERROR',
    'RATE_LIMITED',
  ]) {
    test('the server answering $code is kept as the submit error', () async {
      final repository = FakePartnerRatingsRepository(all: [ratingItem(1)])..saveFailure = JovxApiException(code);
      final controller = _controller(repository);
      await controller.load();

      expect(await controller.submit(stars: 3, reasonId: 'r-price'), isFalse);
      expect(controller.submitErrorCode, code);
      expect(controller.submitting, isFalse);
      expect(controller.mine, isNull);
      // Nothing was saved, so nothing is read again.
      expect(repository.ratingCalls, hasLength(1));

      controller.clearSubmitError();
      expect(controller.submitErrorCode, isNull);
    });
  }

  test('a guest submitting gets AUTH_REQUIRED from the repository', () async {
    final controller = _controller(FakePartnerRatingsRepository(signedIn: false));

    expect(await controller.submit(stars: 5), isFalse);
    expect(controller.submitErrorCode, 'AUTH_REQUIRED');
  });

  test('an unexpected failure becomes a general error and the next try clears it', () async {
    final repository = FakePartnerRatingsRepository()..saveFailure = StateError('boom');
    final controller = _controller(repository);

    expect(await controller.submit(stars: 5), isFalse);
    expect(controller.submitErrorCode, 'REQUEST_FAILED');

    repository.saveFailure = null;
    expect(await controller.submit(stars: 5), isTrue);
    expect(controller.submitErrorCode, isNull);
  });

  test('an own rating hidden by the administration is kept as hidden', () async {
    final repository = FakePartnerRatingsRepository(
      mine: MyPartnerRating(
        stars: 1,
        reasonId: 'r-service',
        reasonLabel: 'الخدمة ضعيفة',
        hidden: true,
        updatedAt: ratedAt,
      ),
    );
    final controller = _controller(repository);
    await controller.load();

    expect(controller.mine?.hidden, isTrue);
    expect(controller.mine?.reasonId, 'r-service');
    // Hidden from the public list, so the totals do not count it.
    expect(controller.summary.count, 0);
  });

  test('a retry after a failed first load is shown as loading, not as failed', () async {
    final repository = FakePartnerRatingsRepository(all: [ratingItem(1)])..ratingsFailure = StateError('offline');
    final controller = _controller(repository);
    await controller.load();
    expect(controller.loadFailed, isTrue);

    final gate = Completer<void>();
    repository
      ..ratingsFailure = null
      ..ratingsGate = gate.future;
    final retry = controller.load();
    expect(controller.loading, isTrue);
    expect(controller.loadFailed, isFalse);
    gate.complete();
    await retry;
    expect(controller.loaded, isTrue);
  });

  test('reading the reasons announces its start, also on a retry', () async {
    final gate = Completer<void>();
    final repository = FakePartnerRatingsRepository()..reasonsGate = gate.future;
    final controller = _controller(repository);
    final seen = <bool>[];
    controller.addListener(() => seen.add(controller.reasonsLoading));

    final reading = controller.loadReasons();
    expect(seen, [true]);
    expect(controller.reasonsLoaded, isFalse);
    gate.complete();
    await reading;
    expect(seen, [true, false]);
    expect(controller.reasonsLoaded, isTrue);
  });

  test('the public ratings show before a slow own rating answers', () async {
    final gate = Completer<void>();
    final repository = FakePartnerRatingsRepository(
      all: [ratingItem(1)],
      mine: MyPartnerRating(stars: 4, updatedAt: ratedAt),
    )..mineGate = gate.future;
    final controller = _controller(repository);

    final loading = controller.load();
    await pumpEventQueue();
    expect(controller.loaded, isTrue);
    expect(controller.loading, isFalse);
    expect(controller.items, hasLength(1));
    expect(controller.mine, isNull);

    var notified = 0;
    controller.addListener(() => notified++);
    gate.complete();
    await loading;
    expect(controller.mine?.stars, 4);
    expect(notified, 1);
  });

  test('a save is reported at once, whatever the refresh after it does', () async {
    final repository = FakePartnerRatingsRepository(all: [ratingItem(1)]);
    final controller = _controller(repository);
    await controller.load();

    final hanging = Completer<void>();
    repository.ratingsGate = hanging.future;
    expect(await controller.submit(stars: 5), isTrue);
    expect(controller.submitting, isFalse);
    expect(controller.submitErrorCode, isNull);
    expect(controller.mine?.stars, 5);
    // The old list stays until the refresh answers.
    expect(controller.items, hasLength(1));

    hanging.complete();
    await pumpEventQueue();
    expect(controller.items, hasLength(2));
    expect(controller.summary.count, 2);
  });

  test('an own rating that could not be read is known as such and read again on request', () async {
    final repository = FakePartnerRatingsRepository(
      all: [ratingItem(1)],
      mine: MyPartnerRating(stars: 3, reasonId: 'r-price', updatedAt: ratedAt),
    )..mineFailure = JovxApiException('NETWORK_ERROR');
    final controller = _controller(repository);
    await controller.load();
    expect(controller.loaded, isTrue);
    expect(controller.mine, isNull);
    expect(controller.mineLoadFailed, isTrue);

    repository.mineFailure = null;
    await controller.retryMine();
    expect(controller.mine?.stars, 3);
    expect(controller.mineLoadFailed, isFalse);

    // Nothing failed any more, so nothing is asked again.
    await controller.retryMine();
    expect(repository.mineCalls, 2);
  });

  test('a guest is not a failed own rating', () async {
    final repository = FakePartnerRatingsRepository(signedIn: false);
    final controller = _controller(repository);
    await controller.load();

    expect(controller.mineLoadFailed, isFalse);
    await controller.retryMine();
    expect(repository.mineCalls, 1);
  });

  test('an unknown partner is unavailable, which another failure is not', () async {
    final repository = FakePartnerRatingsRepository()..ratingsFailure = JovxApiException('PARTNER_NOT_FOUND');
    final controller = _controller(repository);
    await controller.load();
    expect(controller.loadFailed, isTrue);
    expect(controller.partnerUnavailable, isTrue);

    repository.ratingsFailure = JovxApiException('NETWORK_ERROR');
    await controller.load();
    expect(controller.loadFailed, isTrue);
    expect(controller.partnerUnavailable, isFalse);
  });

  test('nothing is announced after dispose', () async {
    final gate = Completer<void>();
    final repository = FakePartnerRatingsRepository()..saveGate = gate.future;
    final controller = _controller(repository);
    final pending = controller.submit(stars: 5);
    controller.dispose();
    gate.complete();

    expect(await pending, isTrue);
  });
}
