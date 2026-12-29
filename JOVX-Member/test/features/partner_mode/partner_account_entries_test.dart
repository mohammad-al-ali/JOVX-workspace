import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_account_screen.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_home_controller.dart';

import '../../support/fake_partner_home.dart';

void main() {
  Future<void> open(WidgetTester tester, {VoidCallback? phone, VoidCallback? ratings, VoidCallback? employees, VoidCallback? pin, VoidCallback? support}) async {
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = PartnerHomeController(repository: FakePartnerHome())..load();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerAccountScreen(
            controller: controller,
            onSignOut: () {},
            signingOut: false,
            onOpenContactPhone: phone,
            onOpenRatings: ratings,
            onOpenEmployees: employees,
            onChangePin: pin,
            onOpenSupport: support,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the contact phone and the ratings are reachable from the account page', (tester) async {
    var phone = 0, ratings = 0, employees = 0;
    await open(tester, phone: () => phone++, ratings: () => ratings++, employees: () => employees++);
    await tester.tap(find.byKey(const Key('partner-open-contact-phone')));
    await tester.tap(find.byKey(const Key('partner-open-ratings')));
    await tester.tap(find.byKey(const Key('partner-open-employees')));
    expect((phone, ratings, employees), (1, 1, 1));
  });

  testWidgets('the owner can change his PIN and write to administration', (tester) async {
    var pin = 0, support = 0;
    await open(tester, pin: () => pin++, support: () => support++);
    await tester.tap(find.byKey(const Key('partner-change-pin')));
    await tester.tap(find.byKey(const Key('partner-open-support')));
    expect((pin, support), (1, 1));
  });

  testWidgets('without the callbacks the entries are not shown', (tester) async {
    await open(tester);
    expect(find.byKey(const Key('partner-open-contact-phone')), findsNothing);
    expect(find.byKey(const Key('partner-open-ratings')), findsNothing);
    expect(find.byKey(const Key('partner-open-employees')), findsNothing);
  });
}
