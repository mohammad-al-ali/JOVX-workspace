import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/points/points_control_screen.dart';

import 'admin_rewards_phase4_test.dart' show RewardsWorkspaceFixture;

void main() {
  testWidgets(
    'the legacy redemption flag is saved exactly as the server holds it',
    (tester) async {
      tester.view.physicalSize = const Size(420, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = RewardsWorkspaceFixture()
        ..pointsRole = 'super_admin'
        ..config['redemption_enabled'] = true
        ..config['partner_purchase_enabled'] = true;
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: PointsControlScreen(repository: repo))),
      );
      await tester.pumpAndSettle();
      expect(find.text('الاستبدال من متجر النقاط'), findsNothing);

      // Turning the master switch off clears the earning channels but never
      // the redemption flag, which has no switch any more.
      await tester.tap(find.text('نظام النقاط فعال'));
      await tester.pumpAndSettle();
      final save = find.text('حفظ إعدادات الكسب والاستبدال');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      await tester.tap(find.text('تأكيد التغييرات'));
      await tester.pumpAndSettle();
      expect(repo.rolloutSaves, 1);
      expect(repo.config['redemption_enabled'], true);
      expect(repo.config['partner_purchase_enabled'], false);
    },
  );
}
