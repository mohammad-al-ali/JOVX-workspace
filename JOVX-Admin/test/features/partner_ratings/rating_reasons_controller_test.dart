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

    expect(await controller().create('  Dirty  '), isNull);
    expect(repository.writes, ['create "Dirty"']);
    expect(labels(), ['Price', 'Late', 'Rude', 'Dirty']);
    expect(state().saving, isFalse);
  });

  test('an empty label is refused without asking the server', () async {
    await open();

    expect(await controller().create('   '), PartnerRatingsFailureKind.invalid);
    expect(await controller().rename(reason('a'), ''), PartnerRatingsFailureKind.invalid);
    expect(repository.writes, isEmpty);
  });

  test('a failed create reports the server reason and adds nothing', () async {
    await open();

    repository.reasonWriteFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.conflict);
    expect(await controller().create('Late'), PartnerRatingsFailureKind.conflict);
    expect(labels(), ['Price', 'Late', 'Rude']);
    expect(state().saving, isFalse);
  });

  test('rename changes only the label', () async {
    await open();

    expect(await controller().rename(reason('b'), ' Very late '), isNull);
    expect(repository.writes, ['update b "Very late" active=true order=2']);
    expect(labels(), ['Price', 'Very late', 'Rude']);

    expect(await controller().rename(reason('b'), 'Very late'), isNull);
    expect(repository.writes.length, 1, reason: 'an unchanged label is not sent');
  });

  test('toggle activates and deactivates, keeping label and position', () async {
    await open();

    expect(await controller().setActive(reason('a'), false), isNull);
    expect(reason('a').active, isFalse);
    expect(await controller().setActive(reason('c'), true), isNull);
    expect(reason('c').active, isTrue);
    expect(repository.writes, ['update a "Price" active=false order=1', 'update c "Rude" active=true order=3']);
    expect(labels(), ['Price', 'Late', 'Rude']);

    expect(await controller().setActive(reason('c'), true), isNull);
    expect(repository.writes.length, 2, reason: 'the state it already has is not sent');
  });

  test('a failed update reports the reason and shows what the server still has', () async {
    await open();

    repository.reasonWriteFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.unknownReason);
    expect(await controller().setActive(reason('a'), false), PartnerRatingsFailureKind.unknownReason);
    expect(reason('a').active, isTrue);

    repository.reasonWriteFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.forbidden);
    expect(await controller().rename(reason('a'), 'Cost'), PartnerRatingsFailureKind.forbidden);
    expect(labels(), ['Price', 'Late', 'Rude']);
  });

  test('moving sends the whole new order once', () async {
    await open();

    expect(await controller().move(reason('b'), up: true), isNull);
    expect(labels(), ['Late', 'Price', 'Rude']);
    expect(repository.writes, ['reorder b,a,c']);

    expect(await controller().move(reason('b'), up: false), isNull);
    expect(await controller().move(reason('b'), up: false), isNull);
    expect(labels(), ['Price', 'Rude', 'Late']);
    expect(reason('c').active, isFalse, reason: 'reordering keeps the active flag');
  });

  test('moving past either end does nothing', () async {
    await open();

    expect(await controller().move(reason('a'), up: true), isNull);
    expect(await controller().move(reason('c'), up: false), isNull);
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
    expect(await controller().rename(reason('b'), 'Price'), PartnerRatingsFailureKind.reasonLabelTaken);
    expect(labels(), ['Price', 'Late', 'Rude']);
  });

  test('a failed move keeps the order the server has', () async {
    await open();

    repository.reasonWriteFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.network);
    expect(await controller().move(reason('b'), up: true), PartnerRatingsFailureKind.network);
    expect(labels(), ['Price', 'Late', 'Rude']);
    expect(state().saving, isFalse);
  });
}
