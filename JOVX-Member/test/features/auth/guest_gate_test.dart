import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_guest_gate_strings.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_gate_sheet.dart';
import 'package:jovx_flutter_clean/features/auth/presentation/guest_gate.dart';
import 'package:jovx_flutter_clean/features/auth/presentation/login_screen.dart';
import 'package:jovx_flutter_clean/features/card/presentation/card_activation_screen.dart';
import 'package:jovx_flutter_clean/features/card/presentation/card_guest_invitation.dart';
import 'package:jovx_flutter_clean/features/profile/presentation/profile_guest_body.dart';

class _Member extends JovxController {
  @override
  bool get loggedIn => true;
}

Widget _host(
  JovxController controller, {
  double scale = 1,
  Widget Function(BuildContext)? body,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: Directionality(textDirection: TextDirection.rtl, child: child!),
  ),
  home: Scaffold(
    body: Builder(
      builder: (context) =>
          body?.call(context) ??
          Center(
            child: TextButton(
              key: const Key('host-button'),
              onPressed: () => requireMemberOrGate(context, controller),
              child: const Text('host-page'),
            ),
          ),
    ),
  ),
);

/// A bounded wait: the activation screen's scanner never settles.
Future<void> _go(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 600));
}

void _size(WidgetTester t, [double width = 320]) {
  t.view.physicalSize = Size(width, 700);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

void main() {
  group('the shared gate sheet', () {
    testWidgets('a visitor sees the title, the sentence and both buttons', (
      t,
    ) async {
      final c = JovxController()..continueAsGuest();
      await t.pumpWidget(_host(c));
      await t.tap(find.byKey(const Key('host-button')));
      await t.pumpAndSettle();
      expect(find.text(JovxGuestGateStrings.sheetTitle), findsOneWidget);
      expect(find.text(JovxGuestGateStrings.sheetBody), findsOneWidget);
      expect(find.text(JovxGuestGateStrings.activateCard), findsOneWidget);
      expect(find.text(JovxGuestGateStrings.signIn), findsOneWidget);
    });

    testWidgets('a signed-in member gets no sheet', (t) async {
      final c = _Member();
      await t.pumpWidget(_host(c));
      await t.tap(find.byKey(const Key('host-button')));
      await t.pumpAndSettle();
      expect(find.byType(JovxGateSheet), findsNothing);
    });

    testWidgets(
      'sign in opens on top; backing out leaves a visitor on the page',
      (t) async {
        final c = JovxController()..continueAsGuest();
        await t.pumpWidget(_host(c));
        await t.tap(find.byKey(const Key('host-button')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('guest-gate-sign-in')));
        await t.pumpAndSettle();
        expect(find.byType(JovxGateSheet), findsNothing);
        expect(find.byType(LoginScreen), findsOneWidget);

        Navigator.of(t.element(find.byType(LoginScreen))).pop();
        await t.pumpAndSettle();
        expect(find.byType(LoginScreen), findsNothing);
        expect(find.text('host-page'), findsOneWidget);
        expect(c.guest, isTrue);
        expect(c.loggedIn, isFalse);
      },
    );

    testWidgets('a pushed sign-in that succeeds pops back to the first route', (
      t,
    ) async {
      // LoginScreen finishes a successful sign-in with
      // popUntil(isFirst); the first route is the app's home, which builds the
      // shell for a signed-in account (same AppShell key as for a guest).
      final c = JovxController()..continueAsGuest();
      await t.pumpWidget(_host(c));
      await t.tap(find.byKey(const Key('host-button')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('guest-gate-sign-in')));
      await t.pumpAndSettle();
      Navigator.of(
        t.element(find.byType(LoginScreen)),
      ).popUntil((route) => route.isFirst);
      await t.pumpAndSettle();
      expect(find.text('host-page'), findsOneWidget);
    });

    testWidgets('activate your card opens the activation screen on top', (
      t,
    ) async {
      final c = JovxController()..continueAsGuest();
      await t.pumpWidget(_host(c));
      await t.tap(find.byKey(const Key('host-button')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('guest-gate-activate')));
      await _go(t);
      expect(find.byType(CardActivationScreen), findsOneWidget);
      expect(c.guest, isTrue);
    });

    testWidgets('a finished activation opens the sign-in screen on top, the '
        'visitor is still a guest', (t) async {
      final c = JovxController()..continueAsGuest();
      await t.pumpWidget(
        _host(
          c,
          body: (context) => TextButton(
            key: const Key('host-activate'),
            onPressed: () => openGuestCardActivation(
              Navigator.of(context),
              c,
              activationBuilder: (inner) => Scaffold(
                body: TextButton(
                  key: const Key('fake-done'),
                  onPressed: () => Navigator.of(inner).pop(true),
                  child: const Text('done'),
                ),
              ),
            ),
            child: const Text('go'),
          ),
        ),
      );
      await t.tap(find.byKey(const Key('host-activate')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('fake-done')));
      await _go(t);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(c.guest, isTrue);
    });

    testWidgets('backing out of the activation leaves him on his page', (
      t,
    ) async {
      final c = JovxController()..continueAsGuest();
      await t.pumpWidget(
        _host(
          c,
          body: (context) => TextButton(
            key: const Key('host-activate'),
            onPressed: () => openGuestCardActivation(
              Navigator.of(context),
              c,
              activationBuilder: (inner) => Scaffold(
                body: TextButton(
                  key: const Key('fake-back'),
                  onPressed: () => Navigator.of(inner).pop(),
                  child: const Text('back'),
                ),
              ),
            ),
            child: const Text('go'),
          ),
        ),
      );
      await t.tap(find.byKey(const Key('host-activate')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('fake-back')));
      await _go(t);
      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byKey(const Key('host-activate')), findsOneWidget);
      expect(c.guest, isTrue);
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('320 px wide at text scale $scale, RTL, no overflow', (
        t,
      ) async {
        _size(t);
        final c = JovxController()..continueAsGuest();
        await t.pumpWidget(_host(c, scale: scale));
        await t.tap(find.byKey(const Key('host-button')));
        await t.pumpAndSettle();
        expect(find.byType(JovxGateSheet), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  });

  group('card tab invitation', () {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('text, both buttons, 320 px at scale $scale', (t) async {
        _size(t);
        final c = JovxController()..continueAsGuest();
        await t.pumpWidget(
          _host(
            c,
            scale: scale,
            body: (_) => CardGuestInvitation(controller: c),
          ),
        );
        expect(find.text(JovxGuestGateStrings.cardInviteTitle), findsOneWidget);
        expect(find.text(JovxGuestGateStrings.cardInviteBody), findsOneWidget);
        await t.ensureVisible(find.byKey(const Key('guest-gate-sign-in')));
        expect(find.byKey(const Key('guest-gate-activate')), findsOneWidget);
        expect(find.byKey(const Key('guest-gate-sign-in')), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('the buttons open their screens on top and stay a visitor', (
      t,
    ) async {
      final c = JovxController()..continueAsGuest();
      await t.pumpWidget(
        _host(c, body: (_) => CardGuestInvitation(controller: c)),
      );
      await t.tap(find.byKey(const Key('guest-gate-activate')));
      await _go(t);
      expect(find.byType(CardActivationScreen), findsOneWidget);
      Navigator.of(t.element(find.byType(CardActivationScreen))).pop();
      await _go(t);
      await t.tap(find.byKey(const Key('guest-gate-sign-in')));
      await t.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(c.guest, isTrue);
    });
  });

  group('guest profile', () {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('has the activate button; 320 px at scale $scale', (t) async {
        _size(t);
        final c = JovxController()..continueAsGuest();
        await t.pumpWidget(
          _host(
            c,
            scale: scale,
            body: (_) => ProfileGuestBody(controller: c),
          ),
        );
        await t.scrollUntilVisible(
          find.byKey(const Key('guest-profile-sign-in')),
          100,
        );
        await t.scrollUntilVisible(
          find.byKey(const Key('guest-profile-activate')),
          100,
        );
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('the activate button opens the activation screen', (t) async {
      final c = JovxController()..continueAsGuest();
      await t.pumpWidget(
        _host(c, body: (_) => ProfileGuestBody(controller: c)),
      );
      await t.tap(find.byKey(const Key('guest-profile-activate')));
      await _go(t);
      expect(find.byType(CardActivationScreen), findsOneWidget);
    });

    testWidgets('the support row opens the shared gate sheet, no old dialog', (
      t,
    ) async {
      final c = JovxController()..continueAsGuest();
      await t.pumpWidget(
        _host(c, body: (_) => ProfileGuestBody(controller: c)),
      );
      await t.scrollUntilVisible(find.byIcon(Icons.support_agent), 100);
      await t.tap(find.byIcon(Icons.support_agent));
      await t.pumpAndSettle();
      expect(find.byType(JovxGateSheet), findsOneWidget);
      expect(find.byKey(const Key('guest-gate-activate')), findsOneWidget);
      expect(find.byKey(const Key('guest-gate-sign-in')), findsOneWidget);
      expect(c.guest, isTrue);
    });
  });
}
