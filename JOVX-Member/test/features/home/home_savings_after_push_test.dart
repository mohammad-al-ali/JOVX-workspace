import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/notifications/services/notification_push_service.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';

import '../member_bar/member_bar_harness.dart';

SavingsSnapshot _savings(int total) => SavingsSnapshot.fromJson({
  'total_savings': total,
  'summary': {'confirmed_count': 1},
});

/// Serves [onServer] on a forced read, as the controller does after a push.
class _SavingsController extends ShellTestController {
  _SavingsController() : super(signedIn: true);

  SavingsSnapshot onServer = _savings(1520);

  @override
  Future<SavingsSnapshot?> refreshSavings({bool force = false}) async {
    if (force || savingsSnapshot == null) {
      savingsSnapshot = onServer;
      notifyListeners();
    }
    return savingsSnapshot;
  }
}

void main() {
  testWidgets('Home shows the new savings when the push of a sale arrives', (tester) async {
    final controller = _SavingsController();
    addTearDown(controller.dispose);
    await pumpShell(tester, controller: controller);
    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('1,520', findRichText: true), findsWidgets);

    controller.onServer = _savings(1920);
    JovxNotificationPushService.instance.incomingRevision.value++;
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('1,920', findRichText: true), findsWidgets);
    expect(find.textContaining('1,520', findRichText: true), findsNothing);
    await closeApp(tester);
  });
}
