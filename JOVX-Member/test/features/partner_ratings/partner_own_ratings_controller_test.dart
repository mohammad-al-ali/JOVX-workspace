import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_own_ratings_controller.dart';

import 'fake_partner_own_ratings_repository.dart';
import 'fake_partner_ratings_repository.dart' show ratingItem;

PartnerOwnRatingsController _controller(FakePartnerOwnRatingsRepository repository, {int pageSize = 2}) {
  final controller = PartnerOwnRatingsController(repository: repository, pageSize: pageSize);
  addTearDown(controller.dispose);
  return controller;
}

void main() {
  test('load reads the totals and the first page', () async {
    final repository = FakePartnerOwnRatingsRepository(all: [for (var i = 0; i < 3; i++) ratingItem(i, stars: 4)]);
    final controller = _controller(repository);

    final loading = controller.load();
    expect(controller.loading, isTrue);
    await loading;

    expect(controller.loading, isFalse);
    expect(controller.loaded, isTrue);
    expect(controller.failure, isNull);
    expect(controller.summary.count, 3);
    expect(controller.summary.average, 4.0);
    expect(controller.items.map((item) => item.memberName), ['عضو 0', 'عضو 1']);
    expect(controller.hasMore, isTrue);
    expect(repository.calls, [(offset: 0, limit: 2)]);
  });

  test('an empty answer is loaded with nothing more to read', () async {
    final controller = _controller(FakePartnerOwnRatingsRepository());

    await controller.load();

    expect(controller.loaded, isTrue);
    expect(controller.items, isEmpty);
    expect(controller.hasMore, isFalse);
  });

  test('load more appends the next pages until the count is reached', () async {
    final repository = FakePartnerOwnRatingsRepository(all: [for (var i = 0; i < 5; i++) ratingItem(i)]);
    final controller = _controller(repository);
    await controller.load();

    await controller.loadMore();
    await controller.loadMore();

    expect(controller.items, hasLength(5));
    expect(controller.hasMore, isFalse);
    expect(repository.calls.map((call) => call.offset), [0, 2, 4]);

    await controller.loadMore();
    expect(repository.calls, hasLength(3));
  });

  test('an empty page ends the list even when the count says otherwise', () async {
    final repository = FakePartnerOwnRatingsRepository(all: [for (var i = 0; i < 4; i++) ratingItem(i)]);
    final controller = _controller(repository);
    await controller.load();

    // The server lost two ratings between the pages but its count is stale.
    final all = repository.all;
    repository.all = all.take(2).toList();
    await controller.loadMore();
    expect(controller.hasMore, isFalse);
  });

  test('a failed load more keeps what is shown and can be repeated', () async {
    final repository = FakePartnerOwnRatingsRepository(all: [for (var i = 0; i < 3; i++) ratingItem(i)]);
    final controller = _controller(repository);
    await controller.load();

    repository.failure = JovxApiException('NETWORK_ERROR');
    await controller.loadMore();
    expect(controller.loadMoreFailed, isTrue);
    expect(controller.items, hasLength(2));
    expect(controller.hasMore, isTrue);

    repository.failure = null;
    await controller.loadMore();
    expect(controller.loadMoreFailed, isFalse);
    expect(controller.items, hasLength(3));
  });

  test('a failed first load is reported and retried by load', () async {
    final repository = FakePartnerOwnRatingsRepository(all: [ratingItem(0)])
      ..failure = JovxApiException('NETWORK_ERROR');
    final controller = _controller(repository);

    await controller.load();
    expect(controller.loaded, isFalse);
    expect(controller.failure, PartnerOwnRatingsFailure.network);

    repository.failure = null;
    await controller.load();
    expect(controller.loaded, isTrue);
    expect(controller.failure, isNull);
    expect(controller.items, hasLength(1));
  });

  test('a failed reload keeps the earlier answer', () async {
    final repository = FakePartnerOwnRatingsRepository(all: [ratingItem(0)]);
    final controller = _controller(repository);
    await controller.load();

    repository.failure = JovxApiException('REQUEST_FAILED');
    await controller.load();

    expect(controller.loaded, isTrue);
    expect(controller.items, hasLength(1));
    expect(controller.failure, PartnerOwnRatingsFailure.other);
  });

  test('a second load while one runs is ignored', () async {
    final gate = Completer<void>();
    final repository = FakePartnerOwnRatingsRepository()..gate = gate.future;
    final controller = _controller(repository);

    final first = controller.load();
    await controller.load();
    gate.complete();
    await first;

    expect(repository.calls, hasLength(1));
  });

  test('failures are told apart by code and status', () {
    PartnerOwnRatingsFailure of(Object error) => PartnerOwnRatingsController.failureOf(error);

    expect(of(JovxApiException('AUTH_REQUIRED', status: 401)), PartnerOwnRatingsFailure.signedOut);
    expect(of(JovxApiException('FORBIDDEN', status: 403)), PartnerOwnRatingsFailure.forbidden);
    expect(of(JovxApiException('ACCESS_DENIED', status: 403)), PartnerOwnRatingsFailure.forbidden);
    expect(of(JovxApiException('PARTNER_NOT_FOUND', status: 404)), PartnerOwnRatingsFailure.partnerNotFound);
    expect(of(JovxApiException('NETWORK_ERROR')), PartnerOwnRatingsFailure.network);
    expect(of(JovxApiException('NETWORK_TIMEOUT')), PartnerOwnRatingsFailure.network);
    expect(of(JovxApiException('INTERNAL_ERROR', status: 500)), PartnerOwnRatingsFailure.other);
    expect(of(StateError('x')), PartnerOwnRatingsFailure.other);
  });
}
