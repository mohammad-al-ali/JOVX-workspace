import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_ratings/domain/partner_ratings.dart';
import 'package:jovx_admin_flutter/features/partner_ratings/partner_ratings_providers.dart';
import 'package:jovx_admin_flutter/features/partner_ratings/presentation/rating_reasons_controller.dart';

import 'partner_ratings_fakes.dart';

void main() {
  late FakePartnerRatingsRepository repository;
  late ProviderContainer container;

  Future<void> open() async {
    container.listen(ratingReasonsControllerProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
  }

  RatingReasonsController controller() => container.read(ratingReasonsControllerProvider.notifier);
  RatingReasonsState state() => container.read(ratingReasonsControllerProvider);
  List<String> labels() => [for (final reason in state().reasons) reason.label];
  RatingReason reason(String id) => state().reasons.firstWhere((item) => item.id == id);

  setUp(() {
    repository = FakePartnerRatingsRepository()
      ..reasons = [fakeReason('b', 'Late', 2), fakeReason('c', 'Rude', 3, active: false), fakeReason('a', 'Price', 1)];
    container = ProviderContainer(overrides: [adminPartnerRatingsRepositoryProvider.overrideWithValue(repository)]);
  });
  tearDown(() => container.dispose());

  test('reasons are listed by sort order, inactive ones included', () async {
    container.listen(ratingReasonsControllerProvider, (_, _) {});
    expect(state().loading, isTrue);
    await Future<void>.delayed(Duration.zero);

    expect(state().loading, isFalse);
    expect(labels(), ['Price', 'Late', 'Rude']);
    expect(reason('c').active, isFalse);
  });

  test('a failed load shows the reason and refresh recovers', () async {
    repository.listFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.network);
    await open();
    expect(state().loadFailure, PartnerRatingsFailureKind.network);
    expect(state().reasons, isEmpty);

    await controller().refresh();
    expect(state().loadFailure, isNull);
    expect(labels().length, 3);
  });

  test('create sends the trimmed label and shows the new reason last', () async {
    await open();

    expect((await controller().create('  Dirty  ')).failure, isNull);
    expect(repository.writes, ['create "Dirty"']);
    expect(labels(), ['Price', 'Late', 'Rude', 'Dirty']);
    expect(state().saving, isFalse);
  });

  test('an empty label is refused without asking the server', () async {
    await open();

    expect((await controller().create('   ')).failure, PartnerRatingsFailureKind.invalid);
    expect((await controller().rename(reason('a'), '')).failure, PartnerRatingsFailureKind.invalid);
    expect(repository.writes, isEmpty);
  });

  test('a failed create reports the server reason and adds nothing', () async {
    await open();

    repository.reasonWriteFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.conflict);
    expect((await controller().create('Late')).failure, PartnerRatingsFailureKind.conflict);
    expect(labels(), ['Price', 'Late', 'Rude']);
    expect(state().saving, isFalse);
  });

  test('rename changes only the label', () async {
    await open();

    expect((await controller().rename(reason('b'), ' Very late ')).failure, isNull);
    expect(repository.writes, ['update b "Very late" active=true order=2']);
    expect(labels(), ['Price', 'Very late', 'Rude']);

    expect((await controller().rename(reason('b'), 'Very late')).failure, isNull);
    expect(repository.writes.length, 1, reason: 'an unchanged label is not sent');
  });

  test('toggle activates and deactivates, keeping label and position', () async {
    await open();

    expect((await controller().setActive(reason('a'), false)).failure, isNull);
    expect(reason('a').active, isFalse);
    expect((await controller().setActive(reason('c'), true)).failure, isNull);
    expect(reason('c').active, isTrue);
    expect(repository.writes, ['update a "Price" active=false order=1', 'update c "Rude" active=true order=3']);
    expect(labels(), ['Price', 'Late', 'Rude']);

    expect((await controller().setActive(reason('c'), true)).failure, isNull);
    expect(repository.writes.length, 2, reason: 'the state it already has is not sent');
  });

  test('a failed update reports the reason and shows what the server still has', () async {
    await open();

    repository.reasonWriteFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.unknownReason);
    expect((await controller().setActive(reason('a'), false)).failure, PartnerRatingsFailureKind.unknownReason);
    expect(reason('a').active, isTrue);

    repository.reasonWriteFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.forbidden);
    expect((await controller().rename(reason('a'), 'Cost')).failure, PartnerRatingsFailureKind.forbidden);
    expect(labels(), ['Price', 'Late', 'Rude']);
  });

  test('moving sends the whole new order once', () async {
    await open();

    expect((await controller().move(reason('b'), up: true)).failure, isNull);
    expect(labels(), ['Late', 'Price', 'Rude']);
    expect(repository.writes, ['reorder b,a,c']);

    expect((await controller().move(reason('b'), up: false)).failure, isNull);
    expect((await controller().move(reason('b'), up: false)).failure, isNull);
    expect(labels(), ['Price', 'Rude', 'Late']);
    expect(reason('c').active, isFalse, reason: 'reordering keeps the active flag');
  });

  test('moving past either end does nothing', () async {
    await open();

    expect((await controller().move(reason('a'), up: true)).failure, isNull);
    expect((await controller().move(reason('c'), up: false)).failure, isNull);
    expect(repository.writes, isEmpty);
    expect(labels(), ['Price', 'Late', 'Rude']);
  });

  test('moving gives reasons that share a number distinct positions', () async {
    repository.reasons = [fakeReason('a', 'Price', 0), fakeReason('b', 'Late', 0), fakeReason('c', 'Rude', 0)];
    await open();
    expect(labels(), ['Price', 'Late', 'Rude'], reason: 'equal numbers keep the server order');

    await controller().move(reason('c'), up: true);
    expect(labels(), ['Price', 'Rude', 'Late']);
    expect({for (final item in state().reasons) item.sortOrder}.length, 3);
  });

  test('a refused rename to a label another reason has says so', () async {
    await open();

    repository.reasonWriteFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.reasonLabelTaken);
    expect((await controller().rename(reason('b'), 'Price')).failure, PartnerRatingsFailureKind.reasonLabelTaken);
    expect(labels(), ['Price', 'Late', 'Rude']);
  });

  test('a failed move keeps the order the server has', () async {
    await open();

    repository.reasonWriteFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.network);
    expect((await controller().move(reason('b'), up: true)).failure, PartnerRatingsFailureKind.network);
    expect(labels(), ['Price', 'Late', 'Rude']);
    expect(state().saving, isFalse);
  });

  test('a change is shown from the server answer, with no second fetch to fail', () async {
    await open();
    // Any fetch of the list from here on would fail.
    repository.listFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.network);

    expect((await controller().move(reason('b'), up: true)).succeeded, isTrue);
    expect(labels(), ['Late', 'Price', 'Rude']);
    expect([for (final item in state().reasons) item.sortOrder], [10, 20, 30], reason: 'the server renumbered');
    expect(state().loadFailure, isNull);

    // The next changes are built on the new numbers and the new order.
    expect((await controller().setActive(reason('b'), false)).succeeded, isTrue);
    expect(repository.writes.last, 'update b "Late" active=false order=10');
    expect((await controller().move(reason('c'), up: true)).succeeded, isTrue);
    expect(repository.writes.last, 'reorder b,c,a');
    expect(repository.calls.where((call) => call == 'reasons').length, 1, reason: 'only the first load');
  });

  test('a refused change whose refresh fails too says the list may be out of date', () async {
    await open();

    repository.reasonWriteFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.forbidden);
    repository.listFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.network);
    expect((await controller().setActive(reason('a'), false)).failure, PartnerRatingsFailureKind.forbidden);
    expect(state().loadFailure, PartnerRatingsFailureKind.network);
    expect(state().saving, isFalse);
    expect(labels(), ['Price', 'Late', 'Rude']);

    await controller().refresh();
    expect(state().loadFailure, isNull);
  });

  test('leaving the screen while a change is on its way throws nothing', () async {
    final leaving = ProviderContainer(
      overrides: [adminPartnerRatingsRepositoryProvider.overrideWithValue(repository)],
    );
    leaving.listen(ratingReasonsControllerProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    final notifier = leaving.read(ratingReasonsControllerProvider.notifier);
    final price = leaving.read(ratingReasonsControllerProvider).reasons.first;

    final hold = repository.holdReasonWrite = Completer<void>();
    final change = notifier.setActive(price, false);
    leaving.dispose();
    hold.complete();
    expect((await change).succeeded, isTrue, reason: 'the server did it; only the screen is gone');

    // The same when the server refuses and the screen is gone before the list is fetched again.
    final again = ProviderContainer(
      overrides: [adminPartnerRatingsRepositoryProvider.overrideWithValue(repository)],
    );
    again.listen(ratingReasonsControllerProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    final second = again.read(ratingReasonsControllerProvider.notifier);
    final first = again.read(ratingReasonsControllerProvider).reasons.first;
    repository.reasonWriteFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.forbidden);
    final refused = second.setActive(first, !first.active);
    again.dispose();
    expect((await refused).failure, PartnerRatingsFailureKind.forbidden);
  });

  test('adding a label that is already in the list says so instead of "added"', () async {
    await open();

    final inactive = await controller().create('Rude');
    expect(inactive.succeeded, isFalse);
    expect(inactive.failure, isNull);
    expect(inactive.existing?.id, 'c');
    expect(inactive.existing?.active, isFalse);

    final active = await controller().create(' Late ');
    expect(active.existing?.id, 'b');
    expect(active.existing?.active, isTrue);
    expect(labels(), ['Price', 'Late', 'Rude']);

    expect((await controller().create('Dirty')).succeeded, isTrue);
  });

  test('a change that is not sent is ignored, not a success', () async {
    await open();

    expect((await controller().rename(reason('a'), 'Price')).ignored, isTrue);
    expect((await controller().setActive(reason('a'), true)).ignored, isTrue);
    expect((await controller().move(reason('a'), up: true)).ignored, isTrue);

    final hold = repository.holdReasonWrite = Completer<void>();
    final first = controller().setActive(reason('a'), false);
    final second = await controller().rename(reason('b'), 'Slow');
    expect(second.ignored, isTrue);
    expect(second.succeeded, isFalse);
    hold.complete();
    expect((await first).succeeded, isTrue);
    expect(repository.writes, ['update a "Price" active=false order=1']);
  });

  test('a reorder refused because the list changed elsewhere refreshes and says so', () async {
    await open();
    // Another administrator added a reason meanwhile: the order on screen no longer holds every reason.
    repository.reasons.add(fakeReason('d', 'Dirty', 4));

    final result = await controller().move(reason('b'), up: true);
    expect(result.failure, PartnerRatingsFailureKind.reasonsChanged);
    expect(labels(), ['Price', 'Late', 'Rude', 'Dirty'], reason: 'the fresh list is shown');

    expect((await controller().move(reason('b'), up: true)).succeeded, isTrue);
    expect(labels(), ['Late', 'Price', 'Rude', 'Dirty']);
  });

  test('a reorder refused while the refresh fails keeps the server wording', () async {
    await open();
    repository.reasons.add(fakeReason('d', 'Dirty', 4));
    repository.listFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.network);

    final result = await controller().move(reason('b'), up: true);
    expect(result.failure, PartnerRatingsFailureKind.invalid, reason: 'nothing was refreshed');
    expect(state().loadFailure, PartnerRatingsFailureKind.network);
  });
}
