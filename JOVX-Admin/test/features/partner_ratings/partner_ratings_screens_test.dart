import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_ratings/domain/partner_ratings.dart';
import 'package:jovx_admin_flutter/features/partner_ratings/partner_ratings_providers.dart';
import 'package:jovx_admin_flutter/features/partner_ratings/presentation/partner_ratings_moderation_screen.dart';
import 'package:jovx_admin_flutter/features/partner_ratings/presentation/partner_ratings_strings.dart';
import 'package:jovx_admin_flutter/features/partner_ratings/presentation/rating_reasons_screen.dart';
import 'package:jovx_admin_flutter/features/partner_ratings/presentation/rating_text_dialog.dart';

import 'partner_ratings_fakes.dart';

const _strings = PartnerRatingsStrings();

void main() {
  late FakePartnerRatingsRepository repository;

  setUp(() => repository = FakePartnerRatingsRepository());

  Future<void> mount(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [adminPartnerRatingsRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        home: Directionality(textDirection: TextDirection.rtl, child: screen),
      ),
    ));
    await tester.pumpAndSettle();
  }

  group('hide dialog', () {
    late List<String?> results;

    Future<void> openDialog(WidgetTester tester) async {
      results = [];
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => results.add(await showHideRatingDialog(context, rating: fakeRating(1))),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('does not close without a reason and says why', (tester) async {
      await openDialog(tester);
      expect(find.text(_strings.hideTitle), findsOneWidget);
      expect(find.text(_strings.hideBody('Member 1', 'Partner p1')), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, _strings.hide));
      await tester.pumpAndSettle();
      expect(find.text(_strings.hideReasonRequired), findsOneWidget);
      expect(results, isEmpty);

      await tester.enterText(find.byType(TextField), '    ');
      await tester.tap(find.widgetWithText(FilledButton, _strings.hide));
      await tester.pumpAndSettle();
      expect(find.text(_strings.hideReasonRequired), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('returns the trimmed reason', (tester) async {
      await openDialog(tester);
      await tester.enterText(find.byType(TextField), '  offensive  ');
      await tester.tap(find.widgetWithText(FilledButton, _strings.hide));
      await tester.pumpAndSettle();
      expect(results, ['offensive']);
      expect(find.text(_strings.hideTitle), findsNothing);
    });

    testWidgets('cancel returns nothing even with text typed', (tester) async {
      await openDialog(tester);
      await tester.enterText(find.byType(TextField), 'spam');
      await tester.tap(find.text(_strings.cancel));
      await tester.pumpAndSettle();
      expect(results, [null]);
    });

    testWidgets('the reason is one line of at most 200 characters, like the server stores it', (tester) async {
      await openDialog(tester);
      expect(tester.widget<TextField>(find.byType(TextField)).maxLength, 200);
      expect(hideReasonMaxLength, 200);

      await tester.enterText(find.byType(TextField), 'two\nlines');
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'twolines');

      await tester.enterText(find.byType(TextField), 'x' * 250);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text.length, 200);
    });
  });

  testWidgets('a reason label is one line of at most 60 characters', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(onPressed: () => showRatingReasonLabelDialog(context), child: const Text('open')),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(find.byType(TextField)).maxLength, 60);
    await tester.enterText(find.byType(TextField), 'a\nb${'x' * 100}');
    final text = tester.widget<TextField>(find.byType(TextField)).controller!.text;
    expect(text.length, 60);
    expect(text.contains('\n'), isFalse);
  });

  group('moderation screen', () {
    testWidgets('shows each rating with its details and status', (tester) async {
      repository.ratings = [
        fakeRating(1, stars: 2, reasonLabel: 'Late'),
        fakeRating(2, hidden: true),
      ];
      await mount(tester, const PartnerRatingsModerationScreen());

      expect(find.text(_strings.moderationTitle), findsOneWidget);
      expect(find.text('Partner p1'), findsNWidgets(2));
      expect(find.text(_strings.memberLine('Member 1')), findsOneWidget);
      expect(find.text(_strings.reasonLine('Late')), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(2 + 5), reason: 'two stars, then five');
      expect(find.byIcon(Icons.star_outline_rounded), findsNWidgets(3));
      expect(find.text(_strings.statusVisible), findsOneWidget);
      expect(find.text(_strings.statusHidden), findsOneWidget);
      expect(find.text(_strings.hiddenReasonLine('spam')), findsOneWidget);
      expect(find.text('01/12/2026'), findsNWidgets(2));
    });

    testWidgets('a rating without names shows placeholders', (tester) async {
      repository.ratings = [fakeRating(1, named: false)];
      await mount(tester, const PartnerRatingsModerationScreen());

      expect(find.text(_strings.unknownPartner), findsOneWidget);
      expect(find.text(_strings.memberLine(_strings.unknownMember)), findsOneWidget);
    });

    testWidgets('hiding asks for the reason, sends it and confirms', (tester) async {
      repository.ratings = [fakeRating(1)];
      await mount(tester, const PartnerRatingsModerationScreen(partnerId: 'p1', partnerName: 'Bakery'));
      expect(find.text(_strings.moderationTitleFor('Bakery')), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, _strings.hide));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'offensive');
      await tester.tap(find.widgetWithText(FilledButton, _strings.hide));
      await tester.pumpAndSettle();

      expect(repository.writes, ['hide rating-1 "offensive"']);
      expect(find.text(_strings.hideDone), findsOneWidget);
      expect(find.text(_strings.statusHidden), findsOneWidget);
      expect(find.widgetWithText(TextButton, _strings.restore), findsOneWidget);
    });

    testWidgets('a refused hide shows the server reason and keeps the rating visible', (tester) async {
      repository.ratings = [fakeRating(1)];
      repository.hideFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.forbidden);
      await mount(tester, const PartnerRatingsModerationScreen());

      await tester.tap(find.widgetWithText(TextButton, _strings.hide));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'spam');
      await tester.tap(find.widgetWithText(FilledButton, _strings.hide));
      await tester.pumpAndSettle();

      expect(find.text(_strings.failure(PartnerRatingsFailureKind.forbidden)), findsOneWidget);
      expect(find.text(_strings.statusVisible), findsOneWidget);

      // The dialog is still open with the reason as typed; a second try goes through.
      expect(find.text(_strings.hideTitle), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'spam');
      expect(find.text(_strings.hideDone), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, _strings.hide));
      await tester.pumpAndSettle();
      expect(find.text(_strings.hideTitle), findsNothing);
      expect(find.text(_strings.hideDone), findsOneWidget);
      expect(repository.writes, ['hide rating-1 "spam"', 'hide rating-1 "spam"']);
    });

    testWidgets('a failed refresh with rows on screen is retried as a refresh', (tester) async {
      repository.ratings = [fakeRating(1)];
      await mount(tester, const PartnerRatingsModerationScreen());

      repository.listFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.network);
      await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text(_strings.failure(PartnerRatingsFailureKind.network)), findsOneWidget);
      expect(find.text(_strings.memberLine('Member 1')), findsOneWidget);

      final before = repository.calls.length;
      await tester.tap(find.text(_strings.retry));
      await tester.pumpAndSettle();
      expect(repository.calls.length, before + 1, reason: 'the retry asks the server');
      expect(repository.calls.last, contains('offset=0'));
      expect(find.text(_strings.failure(PartnerRatingsFailureKind.network)), findsNothing);
    });

    testWidgets('restoring asks to confirm first', (tester) async {
      repository.ratings = [fakeRating(1, hidden: true)];
      await mount(tester, const PartnerRatingsModerationScreen());

      await tester.tap(find.widgetWithText(TextButton, _strings.restore));
      await tester.pumpAndSettle();
      expect(find.text(_strings.restoreTitle), findsOneWidget);
      await tester.tap(find.text(_strings.cancel));
      await tester.pumpAndSettle();
      expect(repository.writes, isEmpty);

      await tester.tap(find.widgetWithText(TextButton, _strings.restore));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, _strings.restore));
      await tester.pumpAndSettle();
      expect(repository.writes, ['restore rating-1']);
      expect(find.text(_strings.restoreDone), findsOneWidget);
      expect(find.text(_strings.statusVisible), findsOneWidget);
    });

    testWidgets('the filter narrows the list', (tester) async {
      repository.ratings = [fakeRating(1), fakeRating(2, hidden: true)];
      await mount(tester, const PartnerRatingsModerationScreen());

      await tester.tap(find.byKey(const Key('search-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('rating-filter-hidden')));
      await tester.pumpAndSettle();
      expect(find.text(_strings.memberLine('Member 2')), findsOneWidget);
      expect(find.text(_strings.memberLine('Member 1')), findsNothing);
    });

    testWidgets('an empty list and a failed load are told apart', (tester) async {
      await mount(tester, const PartnerRatingsModerationScreen());
      expect(find.text(_strings.emptyRatings), findsOneWidget);

      repository.listFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.network);
      await tester.tap(find.byKey(const Key('search-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('rating-filter-visible')));
      await tester.pumpAndSettle();
      expect(find.text(_strings.failure(PartnerRatingsFailureKind.network)), findsOneWidget);
      expect(find.text(_strings.emptyRatings), findsNothing);

      await tester.tap(find.text(_strings.retry));
      await tester.pumpAndSettle();
      expect(find.text(_strings.emptyRatings), findsOneWidget);
    });
  });

  group('reasons screen', () {
    setUp(() {
      repository.reasons = [fakeReason('b', 'Late', 2), fakeReason('a', 'Price', 1), fakeReason('c', 'Rude', 3, active: false)];
    });

    List<String> shownLabels(WidgetTester tester) => [
          for (final text in tester.widgetList<Text>(find.byType(Text)))
            if (const ['Price', 'Late', 'Rude', 'Very late', 'Dirty'].contains(text.data)) text.data!,
        ];

    testWidgets('lists reasons in order with their state', (tester) async {
      await mount(tester, const RatingReasonsScreen());

      expect(find.text(_strings.reasonsTitle), findsOneWidget);
      expect(shownLabels(tester), ['Price', 'Late', 'Rude']);
      expect(find.text(_strings.reasonActive), findsNWidgets(2));
      expect(find.text(_strings.reasonInactive), findsOneWidget);
      final switches = tester.widgetList<Switch>(find.byType(Switch)).map((item) => item.value).toList();
      expect(switches, [true, true, false]);
    });

    testWidgets('the first cannot move up and the last cannot move down', (tester) async {
      await mount(tester, const RatingReasonsScreen());

      final up = tester.widgetList<IconButton>(find.widgetWithIcon(IconButton, Icons.arrow_upward_rounded)).toList();
      final down = tester.widgetList<IconButton>(find.widgetWithIcon(IconButton, Icons.arrow_downward_rounded)).toList();
      expect([for (final button in up) button.onPressed != null], [false, true, true]);
      expect([for (final button in down) button.onPressed != null], [true, true, false]);
    });

    testWidgets('adding needs a label, then the reason appears', (tester) async {
      await mount(tester, const RatingReasonsScreen());

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, _strings.save));
      await tester.pumpAndSettle();
      expect(find.text(_strings.reasonLabelRequired), findsOneWidget);
      expect(repository.writes, isEmpty);

      await tester.enterText(find.byType(TextField), 'Dirty');
      await tester.tap(find.widgetWithText(FilledButton, _strings.save));
      await tester.pumpAndSettle();
      expect(repository.writes, ['create "Dirty"']);
      expect(shownLabels(tester), ['Price', 'Late', 'Rude', 'Dirty']);
      expect(find.text(_strings.reasonAdded), findsOneWidget);
    });

    testWidgets('editing starts from the current label', (tester) async {
      await mount(tester, const RatingReasonsScreen());

      await tester.tap(find.widgetWithIcon(IconButton, Icons.edit_outlined).at(1));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Late');

      await tester.enterText(find.byType(TextField), 'Very late');
      await tester.tap(find.widgetWithText(FilledButton, _strings.save));
      await tester.pumpAndSettle();
      expect(repository.writes, ['update b "Very late" active=true order=2']);
      expect(shownLabels(tester), ['Price', 'Very late', 'Rude']);
    });

    testWidgets('the switch deactivates and the arrows reorder', (tester) async {
      await mount(tester, const RatingReasonsScreen());

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(repository.writes, ['update a "Price" active=false order=1']);
      expect(find.text(_strings.reasonDeactivated), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);

      await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_downward_rounded).first);
      await tester.pumpAndSettle();
      expect(shownLabels(tester), ['Late', 'Price', 'Rude']);
    });

    testWidgets('editing to a label another reason has says so', (tester) async {
      await mount(tester, const RatingReasonsScreen());

      repository.reasonWriteFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.reasonLabelTaken);
      await tester.tap(find.widgetWithIcon(IconButton, Icons.edit_outlined).at(1));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Price');
      await tester.tap(find.widgetWithText(FilledButton, _strings.save));
      await tester.pumpAndSettle();
      expect(find.text(_strings.failure(PartnerRatingsFailureKind.reasonLabelTaken)), findsOneWidget);
      expect(shownLabels(tester), ['Price', 'Late', 'Rude']);

      // The dialog is still open with the label as typed, to be corrected and sent again.
      expect(find.text(_strings.editReason), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Price');
      expect(find.text(_strings.reasonSaved), findsNothing);
      await tester.enterText(find.byType(TextField), 'Slow');
      await tester.tap(find.widgetWithText(FilledButton, _strings.save));
      await tester.pumpAndSettle();
      expect(find.text(_strings.editReason), findsNothing);
      expect(find.text(_strings.reasonSaved), findsOneWidget);
    });

    testWidgets('adding a label that already exists says so, and that it is switched off', (tester) async {
      await mount(tester, const RatingReasonsScreen());

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Rude');
      await tester.tap(find.widgetWithText(FilledButton, _strings.save));
      await tester.pumpAndSettle();
      expect(find.text(_strings.reasonExistsInactive), findsOneWidget);
      expect(find.text(_strings.reasonAdded), findsNothing);
      expect(shownLabels(tester), ['Price', 'Late', 'Rude']);

      ScaffoldMessenger.of(tester.element(find.byType(RatingReasonsScreen))).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Late');
      await tester.tap(find.widgetWithText(FilledButton, _strings.save));
      await tester.pumpAndSettle();
      expect(find.text(_strings.reasonExists), findsOneWidget);
      expect(find.text(_strings.reasonAdded), findsNothing);
    });

    testWidgets('a reorder refused because the list changed shows the fresh list and says so', (tester) async {
      await mount(tester, const RatingReasonsScreen());
      repository.reasons.add(fakeReason('d', 'Dirty', 4));

      await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_downward_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text(_strings.failure(PartnerRatingsFailureKind.reasonsChanged)), findsOneWidget);
      expect(shownLabels(tester), ['Price', 'Late', 'Rude', 'Dirty']);
    });

    testWidgets('a refused change shows the server reason and the list stays', (tester) async {
      await mount(tester, const RatingReasonsScreen());

      repository.reasonWriteFailure = const PartnerRatingsFailure(PartnerRatingsFailureKind.forbidden);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(find.text(_strings.failure(PartnerRatingsFailureKind.forbidden)), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);
    });
  });
}
