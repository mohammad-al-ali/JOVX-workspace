import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_contact_phone_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_contact_phone_controller.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_contact_phone_section.dart';

import 'fake_partner_contact_phone_repository.dart';

Future<PartnerContactPhoneController> _pump(
  WidgetTester tester,
  FakePartnerContactPhoneRepository repository, {
  bool isOwner = true,
}) async {
  final controller = PartnerContactPhoneController(repository: repository, isOwner: isOwner);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: PartnerContactPhoneSection(controller: controller),
          ),
        ),
      ),
    ),
  );
  controller.load();
  await tester.pump();
  await tester.pump();
  return controller;
}

void main() {
  testWidgets('the owner sees the title, the explanation and the stored number', (tester) async {
    await _pump(tester, FakePartnerContactPhoneRepository(stored: '+963944123456'));

    expect(find.text(JovxPartnerContactPhoneStrings.title), findsOneWidget);
    expect(find.text(JovxPartnerContactPhoneStrings.explanation), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('partner-contact-phone-value'))).data, '+963 944 123 456');
    expect(find.byKey(const Key('partner-contact-phone-edit')), findsOneWidget);
    expect(find.text(JovxPartnerContactPhoneStrings.edit), findsOneWidget);
  });

  testWidgets('without a number it says so and that the WhatsApp button will not show', (tester) async {
    await _pump(tester, FakePartnerContactPhoneRepository());

    expect(find.byKey(const Key('partner-contact-phone-none')), findsOneWidget);
    expect(find.text(JovxPartnerContactPhoneStrings.noneHint), findsOneWidget);
    expect(find.text(JovxPartnerContactPhoneStrings.add), findsOneWidget);
  });

  testWidgets('shows a spinner while the number loads', (tester) async {
    final gate = Completer<void>();
    final repository = FakePartnerContactPhoneRepository()..gate = gate.future;

    await _pump(tester, repository);
    expect(find.byKey(const Key('partner-contact-phone-loading')), findsOneWidget);

    gate.complete();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('partner-contact-phone-loading')), findsNothing);
  });

  testWidgets('a failed load shows a message and a retry', (tester) async {
    final repository = FakePartnerContactPhoneRepository(stored: '+963944123456')
      ..failure = JovxApiException('NETWORK_ERROR');

    await _pump(tester, repository);
    expect(find.text(JovxPartnerContactPhoneStrings.network), findsOneWidget);

    repository.failure = null;
    await tester.tap(find.byKey(const Key('partner-contact-phone-retry')));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('partner-contact-phone-load-error')), findsNothing);
    expect(find.byKey(const Key('partner-contact-phone-value')), findsOneWidget);
  });

  testWidgets('edit, type and save sends the text and shows the stored number', (tester) async {
    final repository = FakePartnerContactPhoneRepository();
    await _pump(tester, repository);

    await tester.tap(find.byKey(const Key('partner-contact-phone-edit')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('partner-contact-phone-field')), ' 0944123456 ');
    await tester.tap(find.byKey(const Key('partner-contact-phone-save')));
    await tester.pump();
    await tester.pump();

    expect(repository.saves, ['0944123456']);
    expect(find.byKey(const Key('partner-contact-phone-field')), findsNothing);
    expect(find.byKey(const Key('partner-contact-phone-value')), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('an invalid number shows the Arabic message on the field and keeps editing', (tester) async {
    final repository = FakePartnerContactPhoneRepository(stored: '+963944123456');
    await _pump(tester, repository);
    repository.failure = JovxApiException('INVALID_PHONE_NUMBER', status: 400);

    await tester.tap(find.byKey(const Key('partner-contact-phone-edit')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('partner-contact-phone-field')), 'abc');
    await tester.tap(find.byKey(const Key('partner-contact-phone-save')));
    await tester.pump();
    await tester.pump();

    expect(find.text(JovxPartnerContactPhoneStrings.invalidPhone), findsOneWidget);
    expect(find.byKey(const Key('partner-contact-phone-field')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('partner-contact-phone-field')), 'abcd');
    await tester.pump();
    expect(find.text(JovxPartnerContactPhoneStrings.invalidPhone), findsNothing);
  });

  testWidgets('clear removes the number', (tester) async {
    final repository = FakePartnerContactPhoneRepository(stored: '+963944123456');
    await _pump(tester, repository);

    await tester.tap(find.byKey(const Key('partner-contact-phone-edit')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('partner-contact-phone-clear')));
    await tester.pump();
    await tester.pump();

    expect(repository.saves, [null]);
    expect(find.byKey(const Key('partner-contact-phone-none')), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('cancel leaves the number as it was', (tester) async {
    final repository = FakePartnerContactPhoneRepository(stored: '+963944123456');
    await _pump(tester, repository);

    await tester.tap(find.byKey(const Key('partner-contact-phone-edit')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('partner-contact-phone-field')), '0955000000');
    await tester.tap(find.byKey(const Key('partner-contact-phone-cancel')));
    await tester.pump();

    expect(repository.saves, isEmpty);
    expect(find.byKey(const Key('partner-contact-phone-value')), findsOneWidget);
  });

  testWidgets('an employee sees nothing and nothing is requested', (tester) async {
    final repository = FakePartnerContactPhoneRepository(stored: '+963944123456');

    await _pump(tester, repository, isOwner: false);

    expect(find.byKey(const Key('partner-contact-phone')), findsNothing);
    expect(find.text(JovxPartnerContactPhoneStrings.title), findsNothing);
    expect(find.byKey(const Key('partner-contact-phone-edit')), findsNothing);
    expect(repository.loads, 0);
  });
}
