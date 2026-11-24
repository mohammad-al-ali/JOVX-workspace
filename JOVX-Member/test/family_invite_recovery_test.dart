import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/family/presentation/family_screen.dart';

void main() {
  testWidgets('reissuing an invitation preserves its target fields', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: FamilyInviteDialog(initial: {
      'name': 'Test Family', 'phone': '+12025550101', 'relation': 'Sibling',
    }))));
    final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(fields[0].controller!.text, 'Test Family');
    expect(fields[1].controller!.text, '+12025550101');
    expect(fields[2].controller!.text, 'Sibling');
    expect(tester.takeException(), isNull);
  });
}
