import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_featured_partners_controller.dart';
import 'package:jovx_flutter_clean/features/partners/domain/featured_partners.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';

typedef _Ask = ({int limit, double? latitude, double? longitude});

/// Every request is held until the test answers it, so the order of the
/// answers is the test's to decide.
class _Held implements FeaturedPartnersRepository {
  final asks = <_Ask>[];
  final _pending = <Completer<List<FeaturedPartner>>>[];

  @override
  Future<List<FeaturedPartner>> featured({
    int limit = 6,
    double? latitude,
    double? longitude,
  }) {
    asks.add((limit: limit, latitude: latitude, longitude: longitude));
    final completer = Completer<List<FeaturedPartner>>();
    _pending.add(completer);
    return completer.future;
  }

  void answer(int ask, List<FeaturedPartner> partners) =>
      _pending[ask].complete(partners);

  void fail(int ask) => _pending[ask].completeError(StateError('offline'));
}

FeaturedPartner _partner(String id, {int? distanceMeters}) => FeaturedPartner(
  store: DirectoryStore(
    id: id,
    name: 'شريك $id',
    category: 'الطعام',
    discountPercent: 20,
    tier: PartnerTier.gold,
    distanceMeters: distanceMeters,
  ),
);

List<String> _ids(HomeFeaturedPartnersController controller) => [
  for (final item in controller.partners) item.store.id,
];

/// Lets the microtasks of the controller run.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  const here = (latitude: 33.5, longitude: 36.3);
  const there = (latitude: 34.7, longitude: 36.7);

  late _Held repository;
  late HomeFeaturedPartnersController controller;

  HomeFeaturedPartnersController make({FeaturedPosition? position}) {
    controller = HomeFeaturedPartnersController(
      repository: repository,
      position: position,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  setUp(() => repository = _Held());

  test('without a position the request is exactly the old one', () async {
    make();
    final loading = controller.load();
    expect(repository.asks, [(limit: 3, latitude: null, longitude: null)]);
    repository.answer(0, [_partner('a')]);
    await loading;
    expect(_ids(controller), ['a']);
    expect(controller.partners.single.store.distanceKm, isNull);
  });

  test('a position known at the start goes with the first request', () async {
    make(position: here);
    final loading = controller.load();
    expect(repository.asks, [(limit: 3, latitude: 33.5, longitude: 36.3)]);
    repository.answer(0, [_partner('a', distanceMeters: 1200)]);
    await loading;
    expect(controller.partners.single.store.distanceKm, 1.2);
  });

  test('a position that becomes known asks again with it', () async {
    make();
    final first = controller.load();
    repository.answer(0, [_partner('a')]);
    await first;

    final again = controller.moveTo(here);
    expect(repository.asks.last, (limit: 3, latitude: 33.5, longitude: 36.3));
    repository.answer(1, [_partner('a', distanceMeters: 800)]);
    await again;
    expect(controller.partners.single.store.distanceKm, 0.8);
    expect(repository.asks, hasLength(2));
  });

  test(
    'a position that changes asks again; the same one asks nothing',
    () async {
      make(position: here);
      final first = controller.load();
      repository.answer(0, [_partner('a', distanceMeters: 1)]);
      await first;

      await controller.moveTo(here);
      expect(repository.asks, hasLength(1));

      final moved = controller.moveTo(there);
      expect(repository.asks.last, (limit: 3, latitude: 34.7, longitude: 36.7));
      repository.answer(1, [_partner('a', distanceMeters: 2)]);
      await moved;
      expect(repository.asks, hasLength(2));
    },
  );

  test('a position that goes away asks again without it', () async {
    make(position: here);
    final first = controller.load();
    repository.answer(0, [_partner('a', distanceMeters: 1200)]);
    await first;

    final gone = controller.moveTo(null);
    expect(repository.asks.last, (limit: 3, latitude: null, longitude: null));
    repository.answer(1, [_partner('a')]);
    await gone;
    expect(controller.partners.single.store.distanceKm, isNull);
  });

  test('what is shown stays while the new answer is on its way', () async {
    make();
    final first = controller.load();
    repository.answer(0, [_partner('a'), _partner('b')]);
    await first;

    final notified = <List<String>>[];
    controller.addListener(() => notified.add(_ids(controller)));
    final again = controller.moveTo(here);
    await _settle();
    expect(controller.loading, isTrue);
    expect(_ids(controller), ['a', 'b']);

    repository.answer(1, [_partner('a', distanceMeters: 5), _partner('b')]);
    await again;
    expect(controller.loading, isFalse);
    expect(_ids(controller), ['a', 'b']);
    // Never an empty strip in between.
    expect(notified, isNotEmpty);
    expect(notified.every((ids) => ids.length == 2), isTrue);
  });

  test('a failed new request leaves what is shown', () async {
    make();
    final first = controller.load();
    repository.answer(0, [_partner('a'), _partner('b')]);
    await first;

    final again = controller.moveTo(here);
    repository.fail(1);
    await again;
    expect(_ids(controller), ['a', 'b']);
    expect(controller.partners.first.store.distanceKm, isNull);
    expect(controller.loading, isFalse);
    // And nothing keeps asking: the same position is not asked again.
    await controller.moveTo(here);
    expect(repository.asks, hasLength(2));
  });

  test('a position that arrives while a request is out: the old answer is not '
      'shown and the new position is asked', () async {
    make();
    final first = controller.load();
    expect(repository.asks, hasLength(1));

    final moved = controller.moveTo(here);
    // Still one running request: the same call, not a second one in parallel.
    expect(repository.asks, hasLength(1));
    repository.answer(0, [_partner('stale')]);
    await _settle();
    expect(_ids(controller), isEmpty, reason: 'the answer was for no position');
    expect(repository.asks.last, (limit: 3, latitude: 33.5, longitude: 36.3));
    expect(repository.asks, hasLength(2));

    repository.answer(1, [_partner('fresh', distanceMeters: 900)]);
    await Future.wait([first, moved]);
    expect(_ids(controller), ['fresh']);
  });

  test('when the request for the new position fails, the last good list '
      'stays', () async {
    make();
    final first = controller.load();
    repository.answer(0, [_partner('a')]);
    await first;

    final moved = controller.moveTo(here);
    final movedAgain = controller.moveTo(there);
    repository.answer(1, [_partner('stale')]);
    await _settle();
    repository.fail(2);
    await Future.wait([moved, movedAgain]);
    expect(_ids(controller), ['a']);
  });

  test('a refresh asks with the position held now', () async {
    make(position: here);
    final first = controller.load();
    repository.answer(0, [_partner('a', distanceMeters: 1)]);
    await first;

    final refresh = controller.load();
    expect(repository.asks.last, (limit: 3, latitude: 33.5, longitude: 36.3));
    repository.answer(1, [_partner('a', distanceMeters: 1)]);
    await refresh;
  });

  test('a controller that is gone asks nothing and shows nothing', () async {
    final gone = HomeFeaturedPartnersController(repository: repository);
    final first = gone.load();
    gone.dispose();
    await gone.moveTo(here);
    repository.answer(0, [_partner('a')]);
    await first;
    expect(repository.asks, hasLength(1));
    expect(gone.partners, isEmpty);
  });
}
