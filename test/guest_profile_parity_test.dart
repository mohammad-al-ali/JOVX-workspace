import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/profile/presentation/profile_screen.dart';

void main() {
  test('guest can leave guest mode without clearing a member session', () {
    final controller = JovxController();
    controller.continueAsGuest();
    expect(controller.guest, isTrue);
    controller.leaveGuest();
    expect(controller.guest, isFalse);
  });

  testWidgets('guest profile exposes login and legal entry points', (tester) async {
    final controller = JovxController();
    controller.initializing = false;
    controller.continueAsGuest();

    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          controller: controller,
        ),
      ),
    );
    await tester.pump();

    expect(
      find.text('تسجيل الدخول أو تفعيل البطاقة'),
      findsOneWidget,
    );
    expect(
      find.text('الخصوصية والشروط'),
      findsOneWidget,
    );
    expect(
      find.text('خدمة العملاء'),
      findsOneWidget,
    );
  });
}
