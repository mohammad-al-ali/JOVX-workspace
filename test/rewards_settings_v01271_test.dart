import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/utils/admin_numbers.dart';
import 'package:jovx_admin_flutter/widgets/admin_editor_scope.dart';
import 'package:jovx_admin_flutter/features/points/points_control_screen.dart';
import 'admin_rewards_phase4_test.dart' show RewardsWorkspaceFixture;

void main() {
  test('Arabic, Persian and decimal reward inputs; reject invalid values', () {
    expect(parseAdminWholeNumber('١٠٠٠'), 1000);
    expect(parseAdminWholeNumber('۲۰'), 20);
    expect(parseAdminDecimal('٨٫٥'), 8.5);
    for (final input in ['-1', 'NaN', 'Infinity', '1,2', 'bad']) {
      expect(parseAdminDecimal(input), isNull);
      expect(parseAdminWholeNumber(input), isNull);
    }
    expect(parseAdminWholeNumber('1.5'), isNull);
  });

  testWidgets('editor controllers survive pop until closing animation ends', (tester) async {
    final controller = TextEditingController(text: '١٠');
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) {
      return TextButton(onPressed: () {
        showModalBottomSheet<void>(context: context, builder: (context) => AdminEditorScope(
          controllers: [controller],
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: controller),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('save')),
          ]),
        ));
      }, child: const Text('open'));
    }))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), '٢٠');
    await tester.tap(find.text('save'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(() => controller.addListener(() {}), throwsFlutterError);
  });

  testWidgets('daily login removed; saving cannot re-enable it', (tester) async {
    final repo = RewardsWorkspaceFixture();
    final key = GlobalKey<PointsControlScreenState>();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PointsControlScreen(key: key, repository: repo))));
    await tester.pumpAndSettle();
    expect(find.text('نقاط الدخول اليومية'), findsNothing);
    expect(find.text('مكافأة دخول يومية'), findsNothing);
    await key.currentState!.save();
    await tester.pumpAndSettle();
    expect(repo.dailyPoints, 0);
    expect(repo.config['daily_login_enabled'], false);
    expect(tester.takeException(), isNull);
  });
}
