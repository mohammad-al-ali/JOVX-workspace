import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_rating_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/domain/partner_ratings_repository.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_rating_badge.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_rating_sheet.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_ratings_controller.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_ratings_section.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/rating_stars.dart';

import 'fake_partner_ratings_repository.dart';

Widget _app(Widget child, {TextDirection direction = TextDirection.rtl}) => MaterialApp(
      home: Directionality(
        textDirection: direction,
        child: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: child)),
      ),
    );

Future<PartnerRatingsController> _pumpForm(
  WidgetTester tester,
  FakePartnerRatingsRepository repository, {
  VoidCallback? onSaved,
}) async {
  final controller = PartnerRatingsController(repository: repository, partnerId: 'p1');
  addTearDown(controller.dispose);
  await controller.load();
  await tester.pumpWidget(_app(PartnerRatingForm(controller: controller, onSaved: onSaved)));
  await tester.pump();
  return controller;
}

bool _canSubmit(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(const Key('partner-rating-submit'))).onPressed != null;

List<IconData?> _icons(WidgetTester tester, Finder within) =>
    tester.widgetList<Icon>(find.descendant(of: within, matching: find.byType(Icon))).map((icon) => icon.icon).toList();

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pump();
}

void main() {
  group('rating form', () {
    testWidgets('a reason is required for three stars or fewer and optional above', (tester) async {
      await _pumpForm(tester, FakePartnerRatingsRepository());

      expect(find.text(JovxPartnerRatingStrings.formTitleNew), findsOneWidget);
      expect(find.byKey(const Key('rating-reasons')), findsNothing);
      expect(_canSubmit(tester), isFalse);

      await _tap(tester, 'rating-star-3');
      expect(find.byKey(const Key('rating-reasons')), findsOneWidget);
      expect(find.text(JovxPartnerRatingStrings.reasonTitle), findsOneWidget);
      expect(find.text('الخدمة ضعيفة'), findsOneWidget);
      expect(find.text('الأسعار مرتفعة'), findsOneWidget);
      expect(_canSubmit(tester), isFalse);

      await _tap(tester, 'rating-reason-r-price');
      expect(_canSubmit(tester), isTrue);

      // Four and five stars keep the list, marked optional, with the choice.
      await _tap(tester, 'rating-star-5');
      expect(find.byKey(const Key('rating-reasons')), findsOneWidget);
      expect(find.text(JovxPartnerRatingStrings.reasonTitleOptional), findsOneWidget);
      expect(find.text(JovxPartnerRatingStrings.reasonTitle), findsNothing);
      expect(_icons(tester, find.byKey(const Key('rating-reason-r-price'))), [Icons.radio_button_checked]);
      expect(_canSubmit(tester), isTrue);
    });

    testWidgets('a chosen reason can be taken back, which only four stars or more allow sending',
        (tester) async {
      final repository = FakePartnerRatingsRepository();
      await _pumpForm(tester, repository);

      await _tap(tester, 'rating-star-2');
      await _tap(tester, 'rating-reason-r-service');
      expect(_canSubmit(tester), isTrue);

      // Tapping the chosen reason again unselects it.
      await _tap(tester, 'rating-reason-r-service');
      expect(_icons(tester, find.byKey(const Key('rating-reason-r-service'))), [Icons.radio_button_unchecked]);
      expect(_canSubmit(tester), isFalse);

      await _tap(tester, 'rating-star-4');
      expect(_canSubmit(tester), isTrue);
      await _tap(tester, 'partner-rating-submit');
      expect(repository.saveCalls.single, (stars: 4, reasonId: null));
    });

    testWidgets('four stars with a chosen reason send it', (tester) async {
      final repository = FakePartnerRatingsRepository();
      await _pumpForm(tester, repository);

      await _tap(tester, 'rating-star-4');
      await _tap(tester, 'rating-reason-r-price');
      await _tap(tester, 'partner-rating-submit');

      expect(repository.saveCalls.single, (stars: 4, reasonId: 'r-price'));
    });

    testWidgets('sends the stars with the chosen reason and reports the save', (tester) async {
      final repository = FakePartnerRatingsRepository();
      var saved = 0;
      final controller = await _pumpForm(tester, repository, onSaved: () => saved++);

      await _tap(tester, 'rating-star-1');
      await _tap(tester, 'rating-reason-r-service');
      await _tap(tester, 'partner-rating-submit');

      expect(repository.saveCalls.single, (stars: 1, reasonId: 'r-service'));
      expect(saved, 1);
      expect(controller.mine?.stars, 1);
      expect(find.byKey(const Key('partner-rating-error')), findsNothing);
    });

    testWidgets('opens filled with the own rating when editing', (tester) async {
      final repository = FakePartnerRatingsRepository(
        mine: MyPartnerRating(stars: 2, reasonId: 'r-price', reasonLabel: 'الأسعار مرتفعة', updatedAt: ratedAt),
      );
      await _pumpForm(tester, repository);

      expect(find.text(JovxPartnerRatingStrings.formTitleEdit), findsOneWidget);
      expect(find.text(JovxPartnerRatingStrings.saveEdit), findsOneWidget);
      expect(_icons(tester, find.byKey(const Key('rating-star-2'))), [Icons.star_rounded]);
      expect(_icons(tester, find.byKey(const Key('rating-star-3'))), [Icons.star_border_rounded]);
      expect(_icons(tester, find.byKey(const Key('rating-reason-r-price'))), [Icons.radio_button_checked]);
      expect(_canSubmit(tester), isTrue);
    });

    testWidgets('a guest is told to sign in when submitting', (tester) async {
      var saved = 0;
      await _pumpForm(tester, FakePartnerRatingsRepository(signedIn: false), onSaved: () => saved++);

      await _tap(tester, 'rating-star-5');
      await _tap(tester, 'partner-rating-submit');

      expect(find.text(JovxPartnerRatingStrings.errorAuthRequired), findsOneWidget);
      expect(saved, 0);

      // Changing the form removes the old message.
      await _tap(tester, 'rating-star-4');
      expect(find.byKey(const Key('partner-rating-error')), findsNothing);
    });

    testWidgets('a server refusal is worded for the member', (tester) async {
      final repository = FakePartnerRatingsRepository()..saveFailure = JovxApiException('PARTNER_NOT_ACTIVE');
      await _pumpForm(tester, repository);

      await _tap(tester, 'rating-star-5');
      await _tap(tester, 'partner-rating-submit');

      expect(find.text(JovxPartnerRatingStrings.errorPartnerNotActive), findsOneWidget);
    });

    testWidgets('reasons that fail to load can be retried', (tester) async {
      final repository = FakePartnerRatingsRepository()..reasonsFailure = StateError('offline');
      await _pumpForm(tester, repository);

      await _tap(tester, 'rating-star-1');
      expect(find.text(JovxPartnerRatingStrings.reasonsLoadFailed), findsOneWidget);

      repository.reasonsFailure = null;
      await _tap(tester, 'rating-reasons-retry');
      expect(find.byKey(const Key('rating-reason-r-service')), findsOneWidget);
    });

    testWidgets('a screen reader can pick a reason', (tester) async {
      final handle = tester.ensureSemantics();
      final repository = FakePartnerRatingsRepository();
      await _pumpForm(tester, repository);
      await _tap(tester, 'rating-star-2');
      expect(_canSubmit(tester), isFalse);

      tester.semantics.tap(find.semantics.byLabel('الأسعار مرتفعة'));
      await tester.pump();

      expect(_icons(tester, find.byKey(const Key('rating-reason-r-price'))), [Icons.radio_button_checked]);
      expect(_canSubmit(tester), isTrue);
      handle.dispose();
    });

    testWidgets('an edit saved before the reasons arrive keeps the stored reason', (tester) async {
      final gate = Completer<void>();
      final repository = FakePartnerRatingsRepository(
        mine: MyPartnerRating(stars: 5, reasonId: 'r-price', reasonLabel: 'الأسعار مرتفعة', updatedAt: ratedAt),
      )..reasonsGate = gate.future;
      await _pumpForm(tester, repository);
      expect(find.byKey(const Key('rating-reasons-loading')), findsOneWidget);

      await _tap(tester, 'rating-star-4');
      await _tap(tester, 'partner-rating-submit');

      expect(repository.saveCalls.single, (stars: 4, reasonId: 'r-price'));
      gate.complete();
      await tester.pump();
    });

    testWidgets('a stored reason the server no longer offers is dropped once the list is known', (tester) async {
      final repository = FakePartnerRatingsRepository(
        mine: MyPartnerRating(stars: 2, reasonId: 'r-gone', reasonLabel: 'قديم', updatedAt: ratedAt),
      );
      await _pumpForm(tester, repository);

      expect(find.byKey(const Key('rating-reason-r-price')), findsOneWidget);
      expect(_canSubmit(tester), isFalse);

      await _tap(tester, 'rating-star-5');
      await _tap(tester, 'partner-rating-submit');
      expect(repository.saveCalls.single, (stars: 5, reasonId: null));
    });

    testWidgets('retrying the reasons shows progress', (tester) async {
      final repository = FakePartnerRatingsRepository()..reasonsFailure = StateError('offline');
      await _pumpForm(tester, repository);
      await _tap(tester, 'rating-star-1');
      expect(find.byKey(const Key('rating-reasons-retry')), findsOneWidget);

      final gate = Completer<void>();
      repository
        ..reasonsFailure = null
        ..reasonsGate = gate.future;
      await _tap(tester, 'rating-reasons-retry');
      expect(find.byKey(const Key('rating-reasons-loading')), findsOneWidget);
      expect(find.byKey(const Key('rating-reasons-retry')), findsNothing);

      gate.complete();
      await tester.pump();
      expect(find.byKey(const Key('rating-reason-r-service')), findsOneWidget);
    });

    testWidgets('without any reason on the server a low rating is explained and a high one needs none',
        (tester) async {
      final repository = FakePartnerRatingsRepository()..offered = const [];
      await _pumpForm(tester, repository);

      await _tap(tester, 'rating-star-3');
      expect(find.text(JovxPartnerRatingStrings.noReasonsAvailable), findsOneWidget);
      expect(_canSubmit(tester), isFalse);

      await _tap(tester, 'rating-star-4');
      expect(find.byKey(const Key('rating-reasons')), findsNothing);
      expect(_canSubmit(tester), isTrue);
    });

    test('a timeout reads as a network problem and a refusal does not ask to try again', () {
      expect(partnerRatingErrorText('NETWORK_TIMEOUT'), JovxPartnerRatingStrings.errorNetwork);
      expect(partnerRatingErrorText('NETWORK_ERROR'), JovxPartnerRatingStrings.errorNetwork);
      for (final code in const ['FORBIDDEN', 'HTTP_403']) {
        expect(partnerRatingErrorText(code), JovxPartnerRatingStrings.errorForbidden);
      }
      expect(JovxPartnerRatingStrings.errorForbidden, isNot(contains('حاول')));
    });

    test('every failure code has its own message', () {
      const codes = [
        'INVALID_STARS',
        'REASON_REQUIRED',
        'UNKNOWN_REASON',
        'PARTNER_NOT_FOUND',
        'PARTNER_NOT_ACTIVE',
        'RATING_NOT_FOUND',
        'AUTH_REQUIRED',
        'NETWORK_ERROR',
        'RATE_LIMITED',
      ];
      final texts = codes.map(partnerRatingErrorText).toSet();
      expect(texts, hasLength(codes.length));
      expect(texts, isNot(contains(JovxPartnerRatingStrings.errorGeneric)));
      expect(partnerRatingErrorText('SOMETHING_ELSE'), JovxPartnerRatingStrings.errorGeneric);
      expect(partnerRatingErrorText('INVALID_REQUEST'), JovxPartnerRatingStrings.errorGeneric);
    });
  });

  group('ratings section', () {
    testWidgets('a partner without ratings shows the empty state and the rate button', (tester) async {
      await tester.pumpWidget(_app(PartnerRatingsSection(partnerId: 'p1', repository: FakePartnerRatingsRepository())));
      expect(find.byKey(const Key('partner-ratings-loading')), findsOneWidget);
      await tester.pump();

      expect(find.text(JovxPartnerRatingStrings.sectionTitle), findsOneWidget);
      expect(find.byKey(const Key('partner-ratings-empty')), findsOneWidget);
      expect(find.text(JovxPartnerRatingStrings.emptyTitle), findsOneWidget);
      expect(find.byKey(const Key('partner-ratings-summary')), findsNothing);
      expect(find.text(JovxPartnerRatingStrings.rate), findsOneWidget);
      expect(find.byKey(const Key('partner-ratings-more')), findsNothing);
    });

    testWidgets('shows the totals, the distribution, the ratings and loads more', (tester) async {
      final repository = FakePartnerRatingsRepository(
        all: [
          ratingItem(1, stars: 2, reasonLabel: 'الأسعار مرتفعة'),
          for (var i = 2; i <= 22; i++) ratingItem(i),
        ],
      );
      await tester.pumpWidget(_app(PartnerRatingsSection(partnerId: 'p1', repository: repository)));
      await tester.pump();

      expect(find.byKey(const Key('partner-ratings-empty')), findsNothing);
      expect(tester.widget<Text>(find.byKey(const Key('partner-ratings-average'))).data, '4.9');
      expect(find.text(JovxPartnerRatingStrings.ratingsCount(22)), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('partner-ratings-bar-5'))).data, '21');
      expect(tester.widget<Text>(find.byKey(const Key('partner-ratings-bar-2'))).data, '1');
      expect(tester.widget<Text>(find.byKey(const Key('partner-ratings-bar-4'))).data, '0');
      expect(find.text('عضو 1'), findsOneWidget);
      expect(find.text('الأسعار مرتفعة'), findsOneWidget);
      expect(find.text('04/12/2026'), findsNWidgets(20));
      expect(find.byKey(const Key('partner-rating-item-19')), findsOneWidget);
      expect(find.byKey(const Key('partner-rating-item-20')), findsNothing);

      await tester.ensureVisible(find.byKey(const Key('partner-ratings-more')));
      await _tap(tester, 'partner-ratings-more');

      expect(find.byKey(const Key('partner-rating-item-21')), findsOneWidget);
      expect(find.byKey(const Key('partner-ratings-more')), findsNothing);
      expect(repository.ratingCalls.last, (offset: 20, limit: 20));
    });

    testWidgets('an own rating hidden by the administration is explained and can be edited', (tester) async {
      final repository = FakePartnerRatingsRepository(
        all: [ratingItem(1)],
        mine: MyPartnerRating(stars: 1, reasonId: 'r-service', hidden: true, updatedAt: ratedAt),
      );
      await tester.pumpWidget(_app(PartnerRatingsSection(partnerId: 'p1', repository: repository)));
      await tester.pump();

      expect(find.byKey(const Key('partner-rating-hidden-note')), findsOneWidget);
      expect(find.text(JovxPartnerRatingStrings.hiddenByAdministration), findsOneWidget);
      expect(find.text(JovxPartnerRatingStrings.editRating), findsOneWidget);
      expect(find.text(JovxPartnerRatingStrings.rate), findsNothing);
    });

    testWidgets('the button opens the form and a saved rating refreshes the section', (tester) async {
      await tester.pumpWidget(_app(PartnerRatingsSection(partnerId: 'p1', repository: FakePartnerRatingsRepository())));
      await tester.pump();

      await tester.tap(find.byKey(const Key('partner-rating-open')));
      await tester.pumpAndSettle();
      expect(find.byType(PartnerRatingForm), findsOneWidget);

      await _tap(tester, 'rating-star-5');
      await tester.tap(find.byKey(const Key('partner-rating-submit')));
      await tester.pumpAndSettle();

      expect(find.byType(PartnerRatingForm), findsNothing);
      expect(find.byKey(const Key('partner-ratings-empty')), findsNothing);
      expect(tester.widget<Text>(find.byKey(const Key('partner-ratings-average'))).data, '5');
      expect(find.text(JovxPartnerRatingStrings.editRating), findsOneWidget);
      expect(find.text(JovxPartnerRatingStrings.saved), findsOneWidget);

      // Lets the confirmation message leave before the test ends.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });

    testWidgets('a failed load offers a retry', (tester) async {
      final repository = FakePartnerRatingsRepository(all: [ratingItem(1)])..ratingsFailure = StateError('offline');
      await tester.pumpWidget(_app(PartnerRatingsSection(partnerId: 'p1', repository: repository)));
      await tester.pump();
      expect(find.text(JovxPartnerRatingStrings.loadFailed), findsOneWidget);

      repository.ratingsFailure = null;
      await _tap(tester, 'partner-ratings-retry');
      expect(find.byKey(const Key('partner-ratings-summary')), findsOneWidget);
    });

    testWidgets('a retry after a failed load shows progress, then the ratings', (tester) async {
      final repository = FakePartnerRatingsRepository(all: [ratingItem(1)])..ratingsFailure = StateError('offline');
      await tester.pumpWidget(_app(PartnerRatingsSection(partnerId: 'p1', repository: repository)));
      await tester.pump();

      final gate = Completer<void>();
      repository
        ..ratingsFailure = null
        ..ratingsGate = gate.future;
      await _tap(tester, 'partner-ratings-retry');
      expect(find.byKey(const Key('partner-ratings-loading')), findsOneWidget);
      expect(find.byKey(const Key('partner-ratings-failed')), findsNothing);

      gate.complete();
      await tester.pump();
      expect(find.byKey(const Key('partner-ratings-summary')), findsOneWidget);
    });

    testWidgets('an unknown partner is shown as unavailable, without a retry', (tester) async {
      final repository = FakePartnerRatingsRepository()..ratingsFailure = JovxApiException('PARTNER_NOT_FOUND');
      await tester.pumpWidget(_app(PartnerRatingsSection(partnerId: 'p1', repository: repository)));
      await tester.pump();

      expect(find.text(JovxPartnerRatingStrings.unavailable), findsOneWidget);
      expect(find.byKey(const Key('partner-ratings-retry')), findsNothing);
      expect(find.byKey(const Key('partner-rating-open')), findsNothing);
    });

    testWidgets('the ratings show while the own rating is still being read', (tester) async {
      final gate = Completer<void>();
      final repository = FakePartnerRatingsRepository(
        all: [ratingItem(1)],
        mine: MyPartnerRating(stars: 5, updatedAt: ratedAt),
      )..mineGate = gate.future;
      await tester.pumpWidget(_app(PartnerRatingsSection(partnerId: 'p1', repository: repository)));
      await tester.pump();

      expect(find.text('عضو 1'), findsOneWidget);
      expect(find.text(JovxPartnerRatingStrings.rate), findsOneWidget);

      gate.complete();
      await tester.pump();
      expect(find.text(JovxPartnerRatingStrings.editRating), findsOneWidget);
    });

    testWidgets('an own rating that failed to load is read again before the form opens', (tester) async {
      final repository = FakePartnerRatingsRepository(
        all: [ratingItem(1)],
        mine: MyPartnerRating(stars: 2, reasonId: 'r-price', updatedAt: ratedAt),
      )..mineFailure = JovxApiException('NETWORK_ERROR');
      await tester.pumpWidget(_app(PartnerRatingsSection(partnerId: 'p1', repository: repository)));
      await tester.pump();
      expect(find.text(JovxPartnerRatingStrings.rate), findsOneWidget);

      repository.mineFailure = null;
      await tester.tap(find.byKey(const Key('partner-rating-open')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(PartnerRatingForm),
          matching: find.text(JovxPartnerRatingStrings.formTitleEdit),
        ),
        findsOneWidget,
      );
      expect(_icons(tester, find.byKey(const Key('rating-star-2'))), [Icons.star_rounded]);
      expect(_icons(tester, find.byKey(const Key('rating-reason-r-price'))), [Icons.radio_button_checked]);
    });

    testWidgets('a guest known to the caller is asked to sign in instead of getting the form', (tester) async {
      var gate = 0;
      final repository = FakePartnerRatingsRepository(all: [ratingItem(1)], signedIn: false);
      await tester.pumpWidget(
        _app(
          PartnerRatingsSection(
            partnerId: 'p1',
            repository: repository,
            signedIn: false,
            onSignedOutTap: () => gate++,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const Key('partner-rating-open')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // The visitor's gate is the caller's callback; no form, no snack.
      expect(find.byType(PartnerRatingForm), findsNothing);
      expect(find.text(JovxPartnerRatingStrings.errorAuthRequired), findsNothing);
      expect(gate, 1);
    });

    testWidgets('uses a controller the caller owns', (tester) async {
      final controller = PartnerRatingsController(
        repository: FakePartnerRatingsRepository(all: [ratingItem(7)]),
        partnerId: 'p1',
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(_app(PartnerRatingsSection(partnerId: 'p1', controller: controller)));

      expect(find.text('عضو 7'), findsOneWidget);
    });
  });

  group('stars and badge', () {
    testWidgets('a fractional average draws full, half and empty stars', (tester) async {
      await tester.pumpWidget(_app(const RatingStars(value: 3.5)));

      expect(_icons(tester, find.byType(RatingStars)), [
        Icons.star_rounded,
        Icons.star_rounded,
        Icons.star_rounded,
        Icons.star_half_rounded,
        Icons.star_border_rounded,
      ]);
      expect(find.bySemanticsLabel(JovxPartnerRatingStrings.starsOutOfFive('3.5')), findsOneWidget);
    });

    testWidgets('stars fill from the right in Arabic and from the left otherwise', (tester) async {
      await tester.pumpWidget(_app(const RatingStars(value: 1)));
      final rtlFull = tester.getCenter(find.byIcon(Icons.star_rounded)).dx;
      final rtlEmpty = tester.getCenter(find.byIcon(Icons.star_border_rounded).first).dx;
      expect(rtlFull, greaterThan(rtlEmpty));
      expect(Icons.star_half_rounded.matchTextDirection, isTrue);

      await tester.pumpWidget(_app(const RatingStars(value: 1), direction: TextDirection.ltr));
      final ltrFull = tester.getCenter(find.byIcon(Icons.star_rounded)).dx;
      final ltrEmpty = tester.getCenter(find.byIcon(Icons.star_border_rounded).first).dx;
      expect(ltrFull, lessThan(ltrEmpty));
    });

    testWidgets('the picker reports the tapped star and names each one', (tester) async {
      final picked = <int>[];
      await tester.pumpWidget(_app(RatingStarPicker(value: 2, onChanged: picked.add)));

      await tester.tap(find.byKey(const Key('rating-star-4')));
      expect(picked, [4]);
      for (var star = 1; star <= 5; star++) {
        expect(find.byTooltip(JovxPartnerRatingStrings.pickStars(star)), findsOneWidget);
      }
      expect(tester.getSize(find.byKey(const Key('rating-star-1'))).width, greaterThanOrEqualTo(48));
    });

    testWidgets('a disabled picker ignores taps', (tester) async {
      final picked = <int>[];
      await tester.pumpWidget(_app(RatingStarPicker(value: 2, onChanged: picked.add, enabled: false)));

      await tester.tap(find.byKey(const Key('rating-star-4')));
      expect(picked, isEmpty);
    });

    testWidgets('the badge shows the average and the count, and nothing without ratings', (tester) async {
      await tester.pumpWidget(_app(const PartnerRatingBadge(average: 4.26, count: 27)));
      expect(find.text('4.3'), findsOneWidget);
      expect(find.text('(27)'), findsOneWidget);

      await tester.pumpWidget(_app(const PartnerRatingBadge(average: 4, count: 3, compact: true)));
      expect(find.text('4'), findsOneWidget);
      expect(find.text('(3)'), findsNothing);

      await tester.pumpWidget(_app(const PartnerRatingBadge(average: null, count: 0)));
      expect(find.byType(Icon), findsNothing);
      expect(tester.getSize(find.byType(PartnerRatingBadge)), Size.zero);
    });
  });
}
