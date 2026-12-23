import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_family_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_get_card_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_guest_gate_strings.dart';
import 'package:jovx_flutter_clean/features/get_card/domain/get_card_contact.dart';
import 'package:jovx_flutter_clean/features/get_card/presentation/get_card_sheet.dart';

class _Contact implements CardContactRepository {
  _Contact(this.phone, {this.fail = false});
  final String? phone;
  final bool fail;
  int reads = 0;

  @override
  Future<String?> whatsappPhone() async {
    reads++;
    if (fail) throw StateError('offline');
    return phone;
  }
}

const _button = Key('get-card-whatsapp');
const _feature = 'امسح واربح';

Future<List<Uri>> _open(
  WidgetTester tester, {
  required bool family,
  required CardContactRepository repository,
  bool opens = true,
  double scale = 1,
}) async {
  final opened = <Uri>[];
  await tester.pumpWidget(MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showGetCardSheet(
              context,
              family: family,
              feature: _feature,
              repository: repository,
              openWhatsApp: (link) async {
                opened.add(link);
                return opens;
              },
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return opened;
}

void main() {
  test('the link carries the digits and the message of each account', () {
    final visitor = GetCardWhatsApp.link('+963 944 123 456', family: false)!;
    expect(visitor.host, 'wa.me');
    expect(visitor.path, '/963944123456');
    expect(visitor.queryParameters['text'], JovxGetCardStrings.visitorMessage);
    final family = GetCardWhatsApp.link('+963944123456', family: true)!;
    expect(family.queryParameters['text'], JovxGetCardStrings.familyMessage);
    expect(JovxGetCardStrings.familyMessage, isNot(JovxGetCardStrings.visitorMessage));
    expect(GetCardWhatsApp.link(' - ', family: false), isNull);
  });

  testWidgets('a visitor gets one button that opens WhatsApp with his question', (tester) async {
    final contact = _Contact('+963944123456');
    final opened = await _open(tester, family: false, repository: contact);
    expect(find.text(JovxGuestGateStrings.sheetTitle), findsOneWidget);
    expect(find.text(JovxGetCardStrings.visitorBody(_feature)), findsOneWidget);
    expect(find.text(JovxGetCardStrings.button), findsOneWidget);
    // Owner decision 2026-12-19: no «activate your card», no «sign in» here.
    expect(find.byKey(const Key('guest-gate-activate')), findsNothing);
    expect(find.byKey(const Key('guest-gate-sign-in')), findsNothing);
    expect(contact.reads, 0);

    await tester.tap(find.byKey(_button));
    await tester.pumpAndSettle();
    expect(find.byKey(_button), findsNothing);
    expect(opened.single.toString(), GetCardWhatsApp.link('+963944123456', family: false).toString());
    expect(find.text(JovxGetCardStrings.unavailable), findsNothing);
  });

  testWidgets('a family member gets the holder-only title and his own message', (tester) async {
    final opened = await _open(tester, family: true, repository: _Contact('+963944123456'));
    expect(find.text(JovxFamilyStrings.holderOnlyTitle), findsOneWidget);
    expect(find.text(JovxGetCardStrings.familyBody), findsOneWidget);
    expect(find.byKey(const Key('family-buy-card')), findsNothing);

    await tester.tap(find.byKey(_button));
    await tester.pumpAndSettle();
    expect(opened.single.queryParameters['text'], JovxGetCardStrings.familyMessage);
  });

  for (final (name, contact, opens) in [
    ('no number is set', _Contact(null), true),
    ('the number cannot be read', _Contact(null, fail: true), true),
    ('nothing opens the link', _Contact('+963944123456'), false),
  ]) {
    testWidgets('says so when $name', (tester) async {
      final opened = await _open(tester, family: false, repository: contact, opens: opens);
      await tester.tap(find.byKey(_button));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(JovxGetCardStrings.unavailable), findsOneWidget);
      expect(opened.length, opens ? 0 : 1);
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
    });
  }

  for (final family in [false, true]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('320 px wide, text scale $scale, family $family: no overflow', (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await _open(tester, family: family, repository: _Contact(null), scale: scale);
        expect(find.byKey(_button), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
