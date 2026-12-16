import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_contact_phone_strings.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/partner_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_profile_models.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_profile_screen.dart';

import 'fake_partner_contact_phone_repository.dart';

/// The legacy profile read, answered in memory.
class _LegacyRepository extends PartnerRepository {
  @override
  Future<PartnerProfileData> profile() async => PartnerProfileData.fromJson({
        'partner': {'id': 'p1', 'name': 'متجر الاختبار'},
        'branch': {'id': 'b1'},
      });
}

Future<void> _pump(
  WidgetTester tester, {
  FakePartnerContactPhoneRepository? contactPhone,
  bool isOwner = false,
}) async {
  tester.view.physicalSize = const Size(800, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: PartnerProfileScreen(
          repository: _LegacyRepository(),
          embedded: true,
          contactPhoneRepository: contactPhone,
          isOwner: isOwner,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('the owner sees the contact phone section in the profile', (tester) async {
    final repository = FakePartnerContactPhoneRepository(stored: '+963944123456');

    await _pump(tester, contactPhone: repository, isOwner: true);

    expect(find.text(JovxPartnerContactPhoneStrings.title), findsOneWidget);
    expect(find.byKey(const Key('partner-contact-phone-value')), findsOneWidget);
    expect(repository.loads, 1);
  });

  testWidgets('an employee does not see the section and nothing is requested', (tester) async {
    final repository = FakePartnerContactPhoneRepository(stored: '+963944123456');

    await _pump(tester, contactPhone: repository);

    expect(find.text('المعلومات العامة'), findsOneWidget);
    expect(find.text(JovxPartnerContactPhoneStrings.title), findsNothing);
    expect(repository.loads, 0);
  });

  testWidgets('without a contact phone repository the profile is as before', (tester) async {
    await _pump(tester, isOwner: true);

    expect(find.text('المعلومات العامة'), findsOneWidget);
    expect(find.text(JovxPartnerContactPhoneStrings.title), findsNothing);
  });
}
