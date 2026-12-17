import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_ratings_controller.dart';

import 'fake_partner_ratings_repository.dart';

void main() {
  test('a visitor does not ask for his own rating; a sign-in can read it', () async {
    final repository = FakePartnerRatingsRepository(all: [ratingItem(1)]);
    final controller = PartnerRatingsController(repository: repository, partnerId: 'p1');
    addTearDown(controller.dispose);

    await controller.load(withMine: false);
    expect(repository.ratingCalls, hasLength(1));
    expect(repository.mineCalls, 0);
    expect(controller.mineLoadFailed, isTrue, reason: 'not read yet');

    // Signed in on the page: the rate button reads it before the form opens.
    await controller.retryMine();
    expect(repository.mineCalls, 1);
    expect(controller.mineLoadFailed, isFalse);
  });

  test('a member still reads his own rating with the list', () async {
    final repository = FakePartnerRatingsRepository(all: [ratingItem(1)]);
    final controller = PartnerRatingsController(repository: repository, partnerId: 'p1');
    addTearDown(controller.dispose);
    await controller.load();
    expect(repository.mineCalls, 1);
  });
}
