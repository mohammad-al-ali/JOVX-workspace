import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_premium_bottom_nav.dart';
import 'package:jovx_flutter_clean/features/card/data/card_repository.dart';
import 'package:jovx_flutter_clean/features/card/presentation/card_qr_sheet.dart';
import 'package:jovx_flutter_clean/features/card/presentation/card_screen.dart';

class _Calls {
  int taps = 0, holds = 0, watchEarn = 0;
  final selected = <int>[];
}

Widget _bar(
  _Calls calls, {
  double width = 390,
  double textScale = 1,
  bool reduceMotion = false,
}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: Size(width, 800),
      textScaler: TextScaler.linear(textScale),
      disableAnimations: reduceMotion,
    ),
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        bottomNavigationBar: JovxPremiumBottomNav(
          selectedIndex: 0,
          onSelected: calls.selected.add,
          onWatchEarnTap: () => calls.watchEarn++,
          onCardTap: () => calls.taps++,
          onCardHold: () => calls.holds++,
        ),
      ),
    ),
  ),
);

final _button = find.byKey(const Key('nav-card-button'));

Future<void> _press(WidgetTester t, Duration held) async {
  final gesture = await t.startGesture(t.getCenter(_button));
  await t.pump();
  await t.pump(held);
  await gesture.up();
  await t.pumpAndSettle();
}

class _Member extends JovxController {
  bool signedIn = true;
  @override
  bool get loggedIn => signedIn;
}

class _Codes extends CardRepository {
  final pending = <Completer<MemberScanToken>>[];
  @override
  Future<MemberScanToken> scanToken() {
    final request = Completer<MemberScanToken>();
    pending.add(request);
    return request.future;
  }
}

MemberScanToken _code(String token, int seconds) => MemberScanToken(
  token: token,
  expiresAt: DateTime.now().add(Duration(seconds: seconds)),
  expiresInSeconds: seconds,
);

void main() {
  testWidgets(
    'home and partners sit right of the card, the store and watch-and-earn left',
    (t) async {
      await t.pumpWidget(_bar(_Calls()));
      final x = [
        for (final label in [
          'الرئيسية',
          'الشركاء',
          'بطاقتي',
          'المتجر',
          'شاهد واربح',
        ])
          t.getCenter(find.text(label)).dx,
      ];
      expect(x, [...x]..sort((a, b) => b.compareTo(a)));
    },
  );

  testWidgets('the bar shows five buttons, the card in the middle', (t) async {
    await t.pumpWidget(_bar(_Calls()));
    final nav = find.byType(JovxPremiumBottomNav);
    // Four buttons and the raised card button.
    expect(
      find.descendant(of: nav, matching: find.byType(InkWell)),
      findsNWidgets(4),
    );
    expect(_button, findsOneWidget);
    for (final label in [
      'الرئيسية',
      'الشركاء',
      'المتجر',
      'بطاقتي',
      'شاهد واربح',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(
      t.getCenter(_button).dx,
      closeTo(t.getCenter(find.byType(Scaffold)).dx, 1),
    );
    // The four buttons of the old bar share the width equally, as before.
    final widths = [
      for (final label in ['الرئيسية', 'الشركاء', 'المتجر', 'شاهد واربح'])
        t
            .getSize(
              find.ancestor(
                of: find.text(label),
                matching: find.byType(InkWell),
              ),
            )
            .width,
    ];
    for (final w in widths) {
      expect(w, closeTo(widths.first, .5));
    }
  });

  testWidgets('the three tabs keep their page positions', (t) async {
    final calls = _Calls();
    await t.pumpWidget(_bar(calls));
    for (final label in ['الرئيسية', 'الشركاء', 'المتجر']) {
      await t.tap(find.text(label));
    }
    expect(calls.selected, [0, 1, 2]);
    expect(calls.watchEarn, 0);
  });

  testWidgets(
    'a tap on watch and earn calls its callback and selects nothing',
    (t) async {
      final calls = _Calls();
      await t.pumpWidget(_bar(calls));
      await t.tap(find.text('شاهد واربح'));
      await t.tap(find.byIcon(Icons.ondemand_video_outlined));
      expect(calls.watchEarn, 2);
      expect(calls.selected, isEmpty);
      expect([calls.taps, calls.holds], [0, 0]);
      // It never looks selected: outlined icon, no filled one.
      expect(find.byIcon(Icons.play_circle_fill_rounded), findsNothing);
    },
  );

  testWidgets('watch and earn is a button that is not a selectable tab', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(_bar(_Calls()));
    SemanticsNode node(String label) =>
        t.getSemantics(find.bySemanticsLabel(RegExp(label)).first);
    final watch = node('شاهد واربح');
    expect(watch.flagsCollection.isButton, isTrue);
    expect(watch.flagsCollection.isSelected, ui.Tristate.none);
    // A real tab still carries the selected state.
    final home = node('الرئيسية');
    expect(home.flagsCollection.isButton, isTrue);
    expect(home.flagsCollection.isSelected, ui.Tristate.isTrue);
    handle.dispose();
  });

  testWidgets('a short press is a tap', (t) async {
    final calls = _Calls();
    await t.pumpWidget(_bar(calls));
    await _press(t, const Duration(milliseconds: 100));
    await _press(t, const Duration(milliseconds: 550));
    expect([calls.taps, calls.holds], [2, 0]);
  });

  testWidgets('holding for 600ms opens the details once, without a tap', (
    t,
  ) async {
    final calls = _Calls();
    await t.pumpWidget(_bar(calls));
    final gesture = await t.startGesture(t.getCenter(_button));
    await t.pump();
    await t.pump(const Duration(milliseconds: 590));
    expect(calls.holds, 0);
    await t.pump(const Duration(milliseconds: 20));
    // It fires while the finger is still down.
    expect(calls.holds, 1);
    await t.pump(const Duration(seconds: 1));
    await gesture.up();
    await t.pumpAndSettle();
    expect([calls.taps, calls.holds], [0, 1]);
  });

  testWidgets('sliding away cancels both actions', (t) async {
    final calls = _Calls();
    await t.pumpWidget(_bar(calls));
    final gesture = await t.startGesture(t.getCenter(_button));
    await t.pump(const Duration(milliseconds: 200));
    await gesture.moveBy(const Offset(0, -120));
    await t.pump(const Duration(seconds: 1));
    await gesture.up();
    await t.pumpAndSettle();
    expect([calls.taps, calls.holds], [0, 0]);
  });

  testWidgets('reduced motion does not shorten the hold', (t) async {
    final calls = _Calls();
    await t.pumpWidget(_bar(calls, reduceMotion: true));
    await _press(t, const Duration(milliseconds: 150));
    expect([calls.taps, calls.holds], [1, 0]);
  });

  for (final settings in [
    (320.0, 1.0),
    (320.0, 1.3),
    (320.0, 1.6),
    (320.0, 2.0),
    (600.0, 1.0),
  ]) {
    testWidgets('bar fits ${settings.$1} at text scale ${settings.$2}', (
      t,
    ) async {
      t.view.physicalSize = Size(settings.$1, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        _bar(_Calls(), width: settings.$1, textScale: settings.$2),
      );
      expect(t.takeException(), isNull);
    });
  }

  test('the API code keeps its expiry and rejects an empty code', () {
    final now = DateTime(2026, 11, 30, 12);
    final code = MemberScanToken.fromApi(
      spring.ScanToken.fromJson({
        'token': 'abc',
        'expiresAt': now
            .add(const Duration(seconds: 45))
            .toUtc()
            .toIso8601String(),
      }),
      now: now,
    );
    expect([code.token, code.expiresInSeconds], ['abc', 45]);
    expect(
      () => MemberScanToken.fromApi(spring.ScanToken.fromJson(const {})),
      throwsA(isA<JovxApiException>()),
    );
  });

  group('card sheet', () {
    late _Member member;
    late _Codes codes;
    setUp(() {
      member = _Member();
      codes = _Codes();
    });
    tearDown(() => member.dispose());

    Future<void> open(WidgetTester t, {VoidCallback? onDetails}) =>
        t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Directionality(
                textDirection: TextDirection.rtl,
                child: CardQrSheet(
                  controller: member,
                  repository: codes,
                  onDetails: onDetails ?? () {},
                ),
              ),
            ),
          ),
        );

    testWidgets('shows the code, its countdown and the details button', (
      t,
    ) async {
      var details = 0;
      await open(t, onDetails: () => details++);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      codes.pending.single.complete(_code('first', 45));
      await t.pump();
      expect(t.widget<MemberQrCode>(find.byType(MemberQrCode)).data, 'first');
      expect(find.textContaining('يتجدد خلال'), findsOneWidget);
      await t.tap(find.byKey(const Key('card-sheet-details')));
      expect(details, 1);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('an expired code is replaced by a new one', (t) async {
      await open(t);
      // Expiry follows the real clock, so this code is already over by the
      // time the first tick looks at it.
      codes.pending.single.complete(
        MemberScanToken(
          token: 'short',
          expiresAt: DateTime.now().add(const Duration(milliseconds: 40)),
          expiresInSeconds: 1,
        ),
      );
      await t.pump();
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await t.pump(const Duration(seconds: 1));
      expect(codes.pending, hasLength(2));
      codes.pending.last.complete(_code('second', 45));
      await t.pump();
      expect(t.widget<MemberQrCode>(find.byType(MemberQrCode)).data, 'second');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a failure explains itself and can be retried', (t) async {
      await open(t);
      codes.pending.single.completeError(JovxApiException('CARD_NOT_ACTIVE'));
      await t.pump();
      expect(find.text(memberCardError('CARD_NOT_ACTIVE')), findsOneWidget);
      expect(find.byType(MemberQrCode), findsNothing);
      await t.tap(find.text('إعادة المحاولة'));
      await t.pump();
      expect(codes.pending, hasLength(2));
      // Answer the retry so its time limit does not outlive the test.
      codes.pending.last.complete(_code('third', 45));
      await t.pump();
      expect(find.byType(MemberQrCode), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a guest is asked to sign in and no code is requested', (
      t,
    ) async {
      member.signedIn = false;
      await open(t);
      expect(find.text('سجّل دخولك لعرض رمز بطاقتك'), findsOneWidget);
      expect(find.byKey(const Key('card-sheet-details')), findsNothing);
      expect(codes.pending, isEmpty);
    });
  });
}
