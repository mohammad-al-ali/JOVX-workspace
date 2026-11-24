import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/focus/admin_focus.dart';
import 'package:jovx_admin_flutter/core/focus/admin_staff_banner.dart';
import 'package:jovx_admin_flutter/features/dashboard/dashboard_screen.dart';
import 'admin_focus_accounts_test.dart';
import 'admin_commerce_phase3_test.dart';

void main() {
  testWidgets(
    'banner follows signed-in identity and never shows another staff name',
    (tester) async {
      for (final focus in AdminFocus.values) {
        await showWorkspace(
          tester,
          DashboardScreen(
            repository: FocusLoginFixture(),
            capabilities: AdminCapabilities.forRole('super_admin'),
            focus: focus,
            active: false,
          ),
        );
        expect(find.byType(AdminStaffBanner), findsOneWidget);
        expect(find.text('أهلًا، مسؤول ${focus.username}'), findsOneWidget);
        for (final other in AdminFocus.values.where((f) => f != focus)) {
          expect(find.text('أهلًا، مسؤول ${other.username}'), findsNothing);
        }
        await tester.pumpWidget(const SizedBox());
      }
    },
  );
  testWidgets('no assigned identity has no staff banner', (tester) async {
    await showWorkspace(
      tester,
      DashboardScreen(
        repository: FocusLoginFixture(),
        capabilities: AdminCapabilities.forRole('super_admin'),
        active: false,
      ),
    );
    expect(find.byType(AdminStaffBanner), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
