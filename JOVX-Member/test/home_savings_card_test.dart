import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_family_strings.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_brand_panel.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_savings_snapshot.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_savings_card.dart';
import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';

const _personal = 12500000, _family = 41250000, _price = 19000000;

Widget _host({
  int personal = _personal,
  int family = _family,
  bool hasActivity = true,
  bool loading = false,
  bool unavailable = false,
  bool stale = false,
  double width = 390,
  double textScale = 1,
  bool reduceMotion = false,
  int? cardPrice = _price,
  int points = 1850,
  bool familyMember = false,
  VoidCallback? onSavingsTap,
  VoidCallback? onPointsTap,
}) {
  return MaterialApp(
    theme: JovxPremiumTheme.light,
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 1000),
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduceMotion,
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: HomeSavingsCard(
                personalSavings: personal,
                familySavings: family,
                cardPrice: cardPrice,
                pointsBalance: points,
                showFamilyScope: !familyMember,
                pointsOfHolder: familyMember,
                hasActivity: hasActivity,
                loading: loading,
                unavailable: unavailable,
                stale: stale,
                onSavingsTap: onSavingsTap,
                onPointsTap: onPointsTap,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

String _amount(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('home-savings-amount'))).data!;

String _points(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('home-savings-points'))).data!;

void main() {
  test('payback is the share of the card price, capped at one', () {
    expect(homeSavingsPayback(0, _price), 0);
    expect(homeSavingsPayback(_price ~/ 2, _price), .5);
    expect(homeSavingsPayback(_price * 3, _price), 1);
    expect(homeSavingsPayback(500, 0), 0);
    expect(homeSavingsPayback(-5, _price), 0);
  });

  test('home snapshot keeps personal savings within the family total', () {
    HomeSavingsSnapshot snapshot(Map<String, dynamic> json) =>
        HomeSavingsSnapshot.fromSavings(SavingsSnapshot.fromJson(json));

    final family = snapshot({
      'family_total_savings': 900,
      'personal_savings': 300,
      'summary': {'confirmed_count': 4},
    });
    expect([family.personalSavings, family.totalSavings], [300, 900]);

    final inflated = snapshot({
      'family_total_savings': 900,
      'personal_savings': 5000,
      'summary': {'confirmed_count': 4},
    });
    expect(inflated.personalSavings, 900);

    final noActivity = snapshot({
      'family_total_savings': 900,
      'personal_savings': 300,
    });
    expect([noActivity.personalSavings, noActivity.totalSavings], [0, 0]);
  });

  testWidgets('savings and points count up from zero to their values', (
    t,
  ) async {
    await t.pumpWidget(_host());
    expect(_amount(t), '0');
    expect(_points(t), '0');
    await t.pump(const Duration(milliseconds: 300));
    expect(_amount(t), isNot('0'));
    expect(_amount(t), isNot(JovxCurrency.formatSyp(_personal)));
    await t.pump(const Duration(seconds: 2));
    expect(_amount(t), JovxCurrency.formatSyp(_personal));
    expect(_points(t), '1,850');
    expect(find.text('إجمالي توفيري'), findsOneWidget);
    expect(find.text('66%'), findsOneWidget);
    expect(find.byKey(const Key('home-savings-progress')), findsOneWidget);
    // The light keeps sweeping along the filled part.
    expect(t.binding.hasScheduledFrame, isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('switching to family changes the total and keeps the points', (
    t,
  ) async {
    await t.pumpWidget(_host());
    await t.pump(const Duration(seconds: 2));
    await t.tap(find.byKey(const Key('home-savings-scope-family')));
    await t.pump();
    expect(find.text('إجمالي توفير عائلتي'), findsOneWidget);
    // The points row never restarts or moves when the switch changes.
    expect(_points(t), '1,850');
    await t.pump(const Duration(seconds: 2));
    expect(_amount(t), JovxCurrency.formatSyp(_family));
    expect(_points(t), '1,850');
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('استردّت عائلتك قيمة البطاقة كاملة'), findsOneWidget);
    await t.tap(find.byKey(const Key('home-savings-scope-personal')));
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    expect(_amount(t), JovxCurrency.formatSyp(_personal));
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'a family member sees only his savings and the holder balance with the line',
    (t) async {
      await t.pumpWidget(_host(familyMember: true));
      await t.pump(const Duration(seconds: 2));
      expect(find.byKey(const Key('home-savings-scope-family')), findsNothing);
      expect(find.byKey(const Key('home-savings-scope-personal')), findsNothing);
      expect(find.text('توفير عائلتي'), findsNothing);
      expect(find.text('إجمالي توفير عائلتي'), findsNothing);
      expect(_amount(t), JovxCurrency.formatSyp(_personal));
      expect(find.text(JovxFamilyStrings.holderBalanceLabel), findsOneWidget);
      expect(find.text(JovxFamilyStrings.pointsGoToHolder), findsOneWidget);
      expect(find.text('رصيد نقاطي'), findsNothing);
      expect(_points(t), '1,850');
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('the holder keeps the switch, «رصيد نقاطي» and no holder line', (
    t,
  ) async {
    await t.pumpWidget(_host());
    await t.pump(const Duration(seconds: 2));
    expect(find.byKey(const Key('home-savings-scope-family')), findsOneWidget);
    expect(find.text('توفير عائلتي'), findsOneWidget);
    expect(find.text('رصيد نقاطي'), findsOneWidget);
    expect(find.text(JovxFamilyStrings.pointsGoToHolder), findsNothing);
  });

  testWidgets('the family member Home card fits 320 px at scale 2.0', (t) async {
    t.view.physicalSize = const Size(320, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(_host(width: 320, textScale: 2, familyMember: true));
    await t.pump(const Duration(seconds: 2));
    expect(t.takeException(), isNull);
  });

  testWidgets('the hint line toggles between remaining and saved-of-price', (
    t,
  ) async {
    await t.pumpWidget(_host());
    await t.pump(const Duration(seconds: 2));
    final remaining = JovxCurrency.formatSyp(_price - _personal);
    expect(find.textContaining('باقي $remaining'), findsOneWidget);
    expect(find.byIcon(Icons.swap_vert_rounded), findsOneWidget);
    await t.tap(find.byKey(const Key('home-savings-hint')));
    await t.pump();
    expect(
      find.textContaining(
        '${JovxCurrency.formatSyp(_personal)} من '
        '${JovxCurrency.formatSyp(_price)} ل.س',
      ),
      findsOneWidget,
    );
  });

  testWidgets('amount and points rows open their screens', (t) async {
    var savings = 0, points = 0;
    await t.pumpWidget(
      _host(onSavingsTap: () => savings++, onPointsTap: () => points++),
    );
    await t.pump(const Duration(seconds: 2));
    await t.tap(find.text('إجمالي توفيري'));
    await t.tap(find.text('رصيد نقاطي'));
    expect([savings, points], [1, 1]);
  });

  for (final settings in [(320.0, 1.0), (320.0, 2.0), (390.0, 1.0)]) {
    testWidgets('fits ${settings.$1} at text scale ${settings.$2}', (t) async {
      t.view.physicalSize = Size(settings.$1, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(_host(width: settings.$1, textScale: settings.$2));
      await t.pump(const Duration(seconds: 2));
      expect(t.takeException(), isNull);
      await t.tap(find.byKey(const Key('home-savings-scope-family')));
      await t.pump(const Duration(seconds: 2));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('unavailable savings shows no fabricated zero', (t) async {
    await t.pumpWidget(
      _host(personal: 0, family: 0, hasActivity: false, unavailable: true),
    );
    await t.pump(const Duration(seconds: 2));
    expect(_amount(t), '—');
    expect(find.text('تعذر تحديث التوفير'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
    expect(find.byIcon(Icons.swap_vert_rounded), findsNothing);
    // The light still crosses the gold points bar.
    expect(t.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('with no progress and no points nothing animates', (t) async {
    await t.pumpWidget(
      _host(
        personal: 0,
        family: 0,
        hasActivity: false,
        unavailable: true,
        points: 0,
      ),
    );
    await t.pumpAndSettle();
    expect(_points(t), '0');
    expect(find.byKey(const Key('home-savings-points-bar')), findsOneWidget);
    expect(t.binding.hasScheduledFrame, isFalse);
  });

  for (final price in [null, 0]) {
    testWidgets('a card price of $price leaves the progress out', (t) async {
      await t.pumpWidget(_host(cardPrice: price));
      await t.pump(const Duration(seconds: 2));
      expect(_amount(t), JovxCurrency.formatSyp(_personal));
      expect(_points(t), '1,850');
      expect(find.byKey(const Key('home-savings-progress')), findsNothing);
      expect(find.byKey(const Key('home-savings-hint')), findsNothing);
      expect(find.textContaining('%'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('without a price the savings messages still show', (t) async {
    await t.pumpWidget(
      _host(cardPrice: null, unavailable: true, hasActivity: false),
    );
    await t.pump(const Duration(seconds: 2));
    expect(find.text('تعذر تحديث التوفير'), findsOneWidget);
    expect(find.byKey(const Key('home-savings-progress')), findsNothing);
  });

  test('the card price is the amount really paid, when there is one', () {
    MemberSnapshot member(Object? paid) => memberSnapshotFromProfile(
      spring.MemberProfile.fromJson({
        'name': 'م',
        if (paid != null) 'paidAmount': paid,
      }),
    );
    expect(member(3000).cardPrice, 3000);
    expect(member(0).cardPrice, isNull);
    expect(member(null).cardPrice, isNull);
  });

  testWidgets('reduced motion shows the values at once and settles', (t) async {
    await t.pumpWidget(_host(reduceMotion: true));
    await t.pumpAndSettle();
    expect(_amount(t), JovxCurrency.formatSyp(_personal));
    expect(_points(t), '1,850');
  });

  testWidgets(
    'the card wears the brand gradient and JOVX mark, out of the way',
    (t) async {
      var savingsTaps = 0;
      await t.pumpWidget(_host(onSavingsTap: () => savingsTaps++));
      await t.pump(const Duration(seconds: 2));
      final card = find.byKey(const Key('home-savings-card'));
      final art = find.descendant(
        of: card,
        matching: find.byType(JovxBrandArtwork),
      );
      expect(art, findsOneWidget);
      final ink = t.widget<Ink>(
        find.descendant(of: card, matching: find.byType(Ink)).first,
      );
      expect((ink.decoration! as BoxDecoration).gradient, jovxBrandGradient);
      expect(
        find.descendant(of: art, matching: find.byType(IgnorePointer)),
        findsWidgets,
      );
      await t.tap(find.byKey(const Key('home-savings-amount')));
      expect(savingsTaps, 1);
    },
  );
}
