import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';
import 'package:jovx_flutter_clean/features/profile/presentation/profile_screen.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';

class _SignedInController extends JovxController {
  _SignedInController() {
    member = MemberSnapshot(
      name: 'Test Member',
      phone: '',
      memberNumber: 'JVX-000000',
      status: 'active',
      planNameAr: '',
      expiresAt: DateTime.now().add(const Duration(days: 30)),
      familySlots: 0,
      daysRemaining: 30,
      savings: 0,
      points: 0,
      avatarUrl: '',
      membershipKind: 'primary',
      primaryMembershipId: '',
      recentTransactions: const [],
    );
  }

  @override
  bool get loggedIn => true;

  @override
  Future<void> refreshMember() async {}

  @override
  Future<SavingsSnapshot?> refreshSavings({bool force = false}) async => null;

  @override
  Future<void> refreshPointsBalance() async {}
}

void main() {
  testWidgets('account screen no longer lists orders, daily prizes or diagnostics', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(home: ProfileScreen(controller: _SignedInController())));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('النقاط والمكافآت'), findsOneWidget);
    expect(find.text('العائلة'), findsOneWidget);
    expect(find.text('طلباتي'), findsNothing);
    expect(find.text('جوائزي اليومية'), findsNothing);
    expect(find.text('تشخيص التطبيق'), findsNothing);
  });
}
