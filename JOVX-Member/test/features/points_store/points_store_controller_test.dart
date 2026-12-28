import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/points_store/domain/pending_reservation_requests.dart';
import 'package:jovx_flutter_clean/features/points_store/domain/points_store_repository.dart';
import 'package:jovx_flutter_clean/features/points_store/presentation/my_reservations_controller.dart';
import 'package:jovx_flutter_clean/features/points_store/presentation/points_store_controller.dart';

import 'points_store_fakes.dart';

/// Where the fixture reservations are dated (2026-12-20 10:00 UTC): the tests never read the real clock.
final _firstSend = DateTime.utc(2026, 12, 20, 9, 59);

void main() {
  test('only the card holder is an audience that reserves', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final (controller, audience) in [
      (HolderController(), PointsStoreAudience.holder),
      (FamilyController(), PointsStoreAudience.family),
      (GuestController(), PointsStoreAudience.visitor),
    ]) {
      addTearDown(controller.dispose);
      expect(PointsStoreAudience.of(controller), audience);
      expect(audience.canReserve, audience == PointsStoreAudience.holder);
    }
  });

  group('PointsStoreController', () {
    late FakePointsStoreRepository repo;
    late int balanceReads;
    late PointsStoreController store;
    late PendingReservationRequests pending;

    setUp(() {
      repo = FakePointsStoreRepository()..catalogue = [product(1), product(2)];
      balanceReads = 0;
      pending = PendingReservationRequests(clock: () => _firstSend);
      store = PointsStoreController(repository: repo, pending: pending, onReserved: () async => balanceReads++);
    });
    tearDown(() {
      store.dispose();
    });

    test('loads the list the server gives, without filtering it', () async {
      await store.load();
      expect(store.loading, isFalse);
      expect(store.loadError, isNull);
      expect(store.products.map((p) => p.id), ['p1', 'p2']);
    });

    test('a failed load keeps the code and a retry recovers', () async {
      repo.productsFailure = JovxApiException('NETWORK_ERROR');
      await store.load();
      expect(store.loadError, 'NETWORK_ERROR');
      expect(store.products, isEmpty);
      await store.load();
      expect(store.loadError, isNull);
      expect(store.products, hasLength(2));
    });

    test('a refresh failure keeps the products already shown', () async {
      await store.load();
      repo.productsFailure = JovxApiException('NETWORK_ERROR');
      await store.load(refresh: true);
      expect(store.products, hasLength(2));
      expect(store.loadError, 'NETWORK_ERROR');
    });

    test('more pages are appended once and not twice', () async {
      repo.catalogue = [product(1), product(2), product(3)];
      repo.moreProducts = true;
      await store.load();
      expect(store.hasMore, isTrue);
      await Future.wait([store.loadMore(), store.loadMore()]);
      expect(repo.productOffsets, [0, 3]);
      expect(store.products, hasLength(3));
      expect(store.hasMore, isFalse);
    });

    test('a reservation succeeds, then the list and the balance are brought up to date', () async {
      await store.load();
      final result = await store.reserve(store.products.first);
      expect(result.ok, isTrue);
      expect(result.reservation!.productId, 'p1');
      expect(store.reservingId, isNull);
      await Future<void>.delayed(Duration.zero);
      expect(balanceReads, 1);
      expect(repo.productOffsets.length, 2, reason: 'the list was read again');
      expect(pending.idFor('p1'), isNull, reason: 'the attempt is over');
    });

    test('every refusal of the server comes back as its code and drops the id', () async {
      await store.load();
      for (final code in [
        'REWARD_FAMILY_NOT_ALLOWED',
        'FORBIDDEN',
        'REWARD_PRODUCT_NOT_FOUND',
        'REWARD_OUT_OF_STOCK',
        'INSUFFICIENT_POINTS',
        'MEMBERSHIP_EXPIRED',
        'CARD_NOT_ACTIVE',
        'REQUEST_ID_REUSED',
      ]) {
        repo.reserveFailure = JovxApiException(code, status: 409);
        final result = await store.reserve(store.products.first);
        expect(result.ok, isFalse, reason: code);
        expect(result.code, code);
        expect(pending.idFor('p1'), isNull, reason: '$code is final: the id is dropped');
      }
      final ids = repo.reserveCalls.map((c) => c.requestId).toSet();
      expect(ids.length, repo.reserveCalls.length, reason: 'a fresh id for every new attempt');
    });

    test('a refusal that says the screen is out of date reloads the list and the balance', () async {
      await store.load();
      for (final code in ['REWARD_OUT_OF_STOCK', 'REWARD_PRODUCT_NOT_FOUND', 'INSUFFICIENT_POINTS']) {
        final reads = balanceReads;
        final loads = repo.productOffsets.length;
        repo.reserveFailure = JovxApiException(code, status: 409);
        await store.reserve(store.products.first);
        await Future<void>.delayed(Duration.zero);
        expect(balanceReads, reads + 1, reason: code);
        expect(repo.productOffsets.length, loads + 1, reason: code);
      }
    });

    test('a refusal about the term or the card changes nothing on screen', () async {
      await store.load();
      for (final code in ['MEMBERSHIP_EXPIRED', 'CARD_NOT_ACTIVE', 'REWARD_FAMILY_NOT_ALLOWED', 'FORBIDDEN']) {
        repo.reserveFailure = JovxApiException(code, status: 409);
        await store.reserve(store.products.first);
        await Future<void>.delayed(Duration.zero);
      }
      expect(balanceReads, 0);
      expect(repo.productOffsets, [0]);
    });

    test('a retry after a lost answer keeps the same request id', () async {
      await store.load();
      repo.reserveFailure = JovxApiException('NETWORK_ERROR');
      final first = await store.reserve(store.products.first);
      expect(first.code, 'NETWORK_ERROR');
      final kept = pending.idFor('p1');
      expect(kept, isNotNull);

      repo.reserveFailure = JovxApiException('NETWORK_TIMEOUT');
      await store.reserve(store.products.first);
      expect(pending.idFor('p1'), kept);

      repo.reserveFailure = JovxApiException('REQUEST_FAILED', status: 503);
      await store.reserve(store.products.first);
      expect(pending.idFor('p1'), kept);

      final done = await store.reserve(store.products.first);
      expect(done.ok, isTrue);
      expect(repo.reserveCalls.map((c) => c.requestId).toSet(), {kept}, reason: 'one attempt, one id');
      expect(pending.idFor('p1'), isNull);
    });

    test('leaving the screen after a lost answer and reserving again reuses the id', () async {
      await store.load();
      repo.reserveFailure = JovxApiException('NETWORK_TIMEOUT');
      await store.reserve(store.products.first);
      final kept = pending.idFor('p1');
      store.dispose();

      // A new screen, a new controller, the same app-wide holder.
      store = PointsStoreController(repository: repo, pending: pending);
      await store.load();
      final done = await store.reserve(store.products.first);
      expect(done.ok, isTrue);
      expect(repo.reserveCalls.map((c) => c.requestId), [kept, kept]);
    });

    test('a lost answer for A, a try on B, and back to A reuses the id of A', () async {
      await store.load();
      repo.reserveFailure = JovxApiException('NETWORK_ERROR');
      await store.reserve(store.products[0]);
      final a = pending.idFor('p1');
      repo.reserveFailure = JovxApiException('NETWORK_ERROR');
      await store.reserve(store.products[1]);
      final b = pending.idFor('p2');
      expect(b, isNot(a));
      expect(pending.idFor('p1'), a, reason: 'B did not replace the id of A');

      await store.reserve(store.products[0]);
      expect(repo.reserveCalls.map((c) => c.productId), ['p1', 'p2', 'p1']);
      expect(repo.reserveCalls.last.requestId, a);
      expect(pending.idFor('p2'), b, reason: 'B is still waiting for its own answer');
    });

    test('another account does not take over a kept id', () async {
      var account = 'one';
      final scoped = PendingReservationRequests(account: () => account);
      final other = PointsStoreController(repository: repo, pending: scoped);
      addTearDown(other.dispose);
      await other.load();
      repo.reserveFailure = JovxApiException('NETWORK_ERROR');
      await other.reserve(other.products.first);
      final first = scoped.idFor('p1');
      account = 'two';
      expect(scoped.idFor('p1'), isNull);
      repo.reserveFailure = JovxApiException('NETWORK_ERROR');
      await other.reserve(other.products.first);
      expect(scoped.idFor('p1'), isNot(first));
    });

    test('a kept id sent again much later returns an earlier reservation and says so', () async {
      var now = DateTime.utc(2026, 12, 20, 10);
      final timed = PointsStoreController(repository: repo, pending: PendingReservationRequests(clock: () => now), clock: () => now);
      addTearDown(timed.dispose);
      await timed.load();
      repo.reserveFailure = JovxApiException('NETWORK_TIMEOUT');
      await timed.reserve(timed.products.first);

      // Seconds later: the same attempt, shown as a new reservation.
      now = now.add(const Duration(seconds: 20));
      repo.reserveFailure = JovxApiException('NETWORK_TIMEOUT');
      final soon = await timed.reserve(timed.products.first);
      expect(soon.ok, isFalse);

      now = now.add(const Duration(hours: 3));
      final late = await timed.reserve(timed.products.first);
      expect(late.ok, isTrue);
      expect(late.earlier, isTrue, reason: 'the server gave back what the first attempt made');
    });

    test('a first tap is never shown as an earlier reservation', () async {
      await store.load();
      final r = await store.reserve(store.products.first);
      expect(r.earlier, isFalse);
    });

    test('a reservation that shows in «حجوزاتي» settles the kept id', () async {
      await store.load();
      repo.reserveFailure = JovxApiException('NETWORK_ERROR');
      await store.reserve(store.products.first);
      expect(pending.idFor('p1'), isNotNull);

      // The fixture reservation is dated 10:00 UTC; the attempt was first sent a minute before.
      final other = PendingReservationRequests(clock: () => _firstSend);
      other.obtain('p1', () => 'x');
      other.settle([reservation(1)]);
      expect(other.idFor('p1'), isNull, reason: 'the attempt landed');

      // A reservation made long before the first send is not this attempt's.
      final later = PendingReservationRequests(clock: () => _firstSend.add(const Duration(days: 2)));
      later.obtain('p1', () => 'y');
      later.settle([reservation(1)]);
      expect(later.idFor('p1'), 'y');

      repo.mine = [reservation(1)];
      final list = MyReservationsController(repository: repo, pending: pending);
      addTearDown(list.dispose);
      await list.load();
      expect(pending.idFor('p1'), isNull);
    });

    test('a double tap sends one request', () async {
      await store.load();
      repo.reserveGate = Completer<void>();
      final first = store.reserve(store.products.first);
      expect(store.reservingId, 'p1');
      final second = await store.reserve(store.products.first);
      final other = await store.reserve(store.products[1]);
      expect(second.code, 'BUSY');
      expect(other.code, 'BUSY');
      repo.reserveGate!.complete();
      expect((await first).ok, isTrue);
      expect(repo.reserveCalls, hasLength(1));
      expect(store.reservingId, isNull);
    });
  });

  group('MyReservationsController', () {
    late FakePointsStoreRepository repo;
    late MyReservationsController list;

    setUp(() {
      repo = FakePointsStoreRepository()
        ..mine = [
          reservation(1),
          reservation(2, status: RewardReservationStatus.cancelled, cancelReason: 'خطأ في السعر'),
        ];
      list = MyReservationsController(repository: repo);
    });
    tearDown(() => list.dispose());

    test('loads every state with the cancel reason', () async {
      await list.load();
      expect(list.reservations, hasLength(2));
      expect(list.reservations.last.cancelReason, 'خطأ في السعر');
    });

    test('an error keeps its code and a retry loads', () async {
      repo.reservationsFailure = JovxApiException('AUTH_REQUIRED');
      await list.load();
      expect(list.loadError, 'AUTH_REQUIRED');
      await list.load();
      expect(list.loadError, isNull);
      expect(list.reservations, hasLength(2));
    });

    test('paging appends the next page', () async {
      repo.mine = [reservation(1), reservation(2), reservation(3)];
      repo.moreReservations = true;
      await list.load();
      await list.loadMore();
      expect(repo.reservationOffsets, [0, 3]);
      expect(list.reservations, hasLength(3));
    });
  });
}
