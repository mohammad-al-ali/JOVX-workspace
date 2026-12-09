import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_rating_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/domain/partner_ratings_repository.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_own_ratings_card.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_own_ratings_controller.dart';

import 'fake_partner_own_ratings_repository.dart';
import 'fake_partner_ratings_repository.dart' show ratedAt, ratingItem;

Widget _app(Widget child, {double textScale = 1}) => MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: child)),
          ),
        ),
      ),
    );

Future<void> _pump(WidgetTester tester, FakePartnerOwnRatingsRepository repository, {double textScale = 1}) async {
  await tester.pumpWidget(_app(PartnerOwnRatingsCard(repository: repository), textScale: textScale));
  await tester.pump();
}

void main() {
  testWidgets('shows a spinner while the first page loads', (tester) async {
    final gate = Completer<void>();
    final repository = FakePartnerOwnRatingsRepository()..gate = gate.future;

    await _pump(tester, repository);
    expect(find.text(JovxPartnerRatingStrings.ownTitle), findsOneWidget);
    expect(find.byKey(const Key('partner-own-ratings-loading')), findsOneWidget);

    gate.complete();
    await tester.pump();
    expect(find.byKey(const Key('partner-own-ratings-loading')), findsNothing);
  });

  testWidgets('shows the summary and the ratings, and loads more', (tester) async {
    final repository = FakePartnerOwnRatingsRepository(
      all: [
        ratingItem(0, stars: 5),
        ratingItem(1, stars: 2, reasonLabel: 'الخدمة ضعيفة'),
        for (var i = 2; i < 25; i++) ratingItem(i, stars: 4),
      ],
    );

    await _pump(tester, repository);

    expect(find.byKey(const Key('partner-ratings-summary')), findsOneWidget);
    expect(find.text(JovxPartnerRatingStrings.ratingsCount(25)), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('partner-ratings-bar-4'))).data, '23');
    expect(find.text('عضو 0'), findsOneWidget);
    expect(find.text('الخدمة ضعيفة'), findsOneWidget);
    expect(find.byKey(const Key('partner-own-rating-item-19')), findsOneWidget);
    expect(find.byKey(const Key('partner-own-rating-item-20')), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('partner-own-ratings-more')));
    await tester.tap(find.byKey(const Key('partner-own-ratings-more')));
    await tester.pump();

    expect(find.byKey(const Key('partner-own-rating-item-24')), findsOneWidget);
    expect(find.byKey(const Key('partner-own-ratings-more')), findsNothing);
    expect(repository.calls.map((call) => call.offset), [0, 20]);
  });

  testWidgets('a failed load more says so and keeps the list', (tester) async {
    final repository = FakePartnerOwnRatingsRepository(all: [for (var i = 0; i < 21; i++) ratingItem(i)]);
    await _pump(tester, repository);

    repository.failure = JovxApiException('NETWORK_ERROR');
    await tester.ensureVisible(find.byKey(const Key('partner-own-ratings-more')));
    await tester.tap(find.byKey(const Key('partner-own-ratings-more')));
    await tester.pump();

    expect(find.text(JovxPartnerRatingStrings.loadMoreFailed), findsOneWidget);
    expect(find.byKey(const Key('partner-own-rating-item-19')), findsOneWidget);
    expect(find.byKey(const Key('partner-own-ratings-more')), findsOneWidget);
  });

  testWidgets('shows the empty state when nobody rated the partner', (tester) async {
    await _pump(tester, FakePartnerOwnRatingsRepository());

    expect(find.byKey(const Key('partner-own-ratings-empty')), findsOneWidget);
    expect(find.text(JovxPartnerRatingStrings.ownEmptyTitle), findsOneWidget);
    expect(find.byKey(const Key('partner-ratings-summary')), findsNothing);
    expect(find.byKey(const Key('partner-own-ratings-more')), findsNothing);
  });

  for (final (error, message) in [
    (JovxApiException('NETWORK_ERROR'), JovxPartnerRatingStrings.errorNetwork),
    (JovxApiException('AUTH_REQUIRED', status: 401), JovxPartnerRatingStrings.ownSignedOut),
    (JovxApiException('FORBIDDEN', status: 403), JovxPartnerRatingStrings.ownForbidden),
    (JovxApiException('PARTNER_NOT_FOUND', status: 404), JovxPartnerRatingStrings.ownPartnerNotFound),
    (JovxApiException('INTERNAL_ERROR', status: 500), JovxPartnerRatingStrings.ownLoadFailed),
  ]) {
    testWidgets('a failed load (${error.code}) shows its message, and retry reads again', (tester) async {
      final repository = FakePartnerOwnRatingsRepository(all: [ratingItem(0)])..failure = error;
      await _pump(tester, repository);

      expect(find.byKey(const Key('partner-own-ratings-failed')), findsOneWidget);
      expect(find.text(message), findsOneWidget);

      repository.failure = null;
      await tester.tap(find.byKey(const Key('partner-own-ratings-retry')));
      await tester.pump();

      expect(find.byKey(const Key('partner-own-ratings-failed')), findsNothing);
      expect(find.byKey(const Key('partner-own-rating-item-0')), findsOneWidget);
      expect(repository.calls, hasLength(2));
    });
  }

  testWidgets('a controller given by the caller is used as is', (tester) async {
    final repository = FakePartnerOwnRatingsRepository(all: [ratingItem(0)]);
    final controller = PartnerOwnRatingsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(_app(PartnerOwnRatingsCard(controller: controller)));

    expect(find.byKey(const Key('partner-own-rating-item-0')), findsOneWidget);
    expect(repository.calls, hasLength(1));
  });

  for (final (name, all, failure) in [
    ('the list', [for (var i = 0; i < 25; i++) ratingItem(i, stars: i % 5 + 1, reasonLabel: _longReason)], null),
    ('the empty state', <Never>[], null),
    ('the error', <Never>[], JovxApiException('FORBIDDEN', status: 403)),
  ]) {
    testWidgets('$name does not overflow at 320 px and text scale 1.3', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = FakePartnerOwnRatingsRepository(
        all: [for (final item in all) item.memberName == 'عضو 0' ? _longNamed : item],
      )..failure = failure;

      await _pump(tester, repository, textScale: 1.3);

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('partner-own-ratings')), findsOneWidget);
    });
  }
}

const _longReason = 'الخدمة كانت بطيئة جداً والموظفون لم يجيبوا على الأسئلة بشكل واضح';

final _longNamed = PartnerRatingItem(
  memberName: 'عبد الرحمن محمد عبد الله الحسيني الشامي الدمشقي',
  stars: 1,
  reasonLabel: _longReason,
  updatedAt: ratedAt,
);
