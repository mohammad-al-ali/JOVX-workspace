import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notification_unread_count.dart';
import 'package:jovx_flutter_clean/features/notifications/services/notification_push_service.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_home_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_shell.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';

import '../../support/fake_partner_home.dart';
import '../member_bar/member_bar_harness.dart';

class _Member extends ShellTestController {
  _Member({required super.signedIn});
  int balanceReads = 0;
  int savingsReads = 0;
  @override
  Future<SavingsSnapshot?> refreshSavings({bool force = false}) async {
    if (force) savingsReads++;
    return null;
  }
  @override
  Future<void> refreshPointsBalance() async => balanceReads++;
}

Future<_Member> _openMember(WidgetTester tester, {required bool signedIn}) async {
  final controller = _Member(signedIn: signedIn);
  addTearDown(controller.dispose);
  final unread = NotificationUnreadCount(
    controller: controller,
    repository: CountingNotificationsRepository(),
  );
  addTearDown(unread.dispose);
  await pumpShell(tester, controller: controller, unread: unread);
  await tester.pump(const Duration(seconds: 3));
  controller.balanceReads = 0;
  return controller;
}

PartnerSaleItem _sale({required bool cancelled}) => PartnerSaleItem(
  id: 's1',
  memberName: 'سامر',
  storeName: 'متجر',
  net: 1000,
  points: 20,
  cancelled: cancelled,
  createdAt: DateTime.utc(2026, 12, 31),
);

void main() {
  testWidgets('a push makes the member\'s points and savings be read again', (tester) async {
    final controller = await _openMember(tester, signedIn: true);
    JovxNotificationPushService.instance.incomingRevision.value++;
    await tester.pump();
    expect(controller.balanceReads, 1);
    expect(controller.savingsReads, 1);
    await closeApp(tester);
  });

  testWidgets('a guest has no balance to read', (tester) async {
    final controller = await _openMember(tester, signedIn: false);
    JovxNotificationPushService.instance.incomingRevision.value++;
    await tester.pump();
    expect(controller.balanceReads, 0);
    await closeApp(tester);
  });

  testWidgets('a push makes the store\'s sales show a cancelled sale', (tester) async {
    mockStorage(tester);
    final home = FakePartnerHome(recent: [_sale(cancelled: false)]);
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerShell(home: home, notifications: CountingNotificationsRepository()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ملغاة'), findsNothing);
    home.recent = [_sale(cancelled: true)];
    JovxNotificationPushService.instance.incomingRevision.value++;
    await tester.pumpAndSettle();
    expect(find.text('ملغاة'), findsOneWidget);
    await closeApp(tester);
  });
}
