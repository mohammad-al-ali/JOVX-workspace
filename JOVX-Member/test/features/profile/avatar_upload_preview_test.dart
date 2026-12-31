import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';
import 'package:jovx_flutter_clean/features/profile/presentation/profile_screen.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';
import 'package:jovx_image_upload/testing.dart';

class _Members extends MemberRepository {
  final uploads = <String>[];

  @override
  Future<String> uploadAvatar(String jpegDataUri) async {
    uploads.add(jpegDataUri);
    return '';
  }
}

class _SignedInController extends JovxController {
  _SignedInController(_Members members) : super(memberRepo: members) {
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
  const channel = MethodChannel('jovx/media_picker');
  final picked = 'data:image/jpeg;base64,${base64Encode(testImageBytes)}';

  Future<_Members> pickFromGallery(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'pickJpegDataUri' ? picked : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
    );
    final members = _Members();
    await tester.pumpWidget(MaterialApp(home: ProfileScreen(controller: _SignedInController(members))));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('profile-avatar-badge')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اختيار من المعرض'));
    await tester.pumpAndSettle();
    return members;
  }

  testWidgets('the account picture is previewed in a circle and sent once confirmed', (tester) async {
    final members = await pickFromGallery(tester);
    expect(find.byKey(const Key('image-preview')), findsOneWidget);
    expect(find.byType(ClipOval), findsWidgets);
    expect(members.uploads, isEmpty);

    await tester.tap(find.byKey(const Key('image-preview-confirm')));
    await tester.pumpAndSettle();
    expect(members.uploads, [picked]);
  });

  testWidgets('cancelling the preview uploads nothing', (tester) async {
    final members = await pickFromGallery(tester);
    await tester.tap(find.byKey(const Key('image-preview-cancel')));
    await tester.pumpAndSettle();
    expect(find.text(ImageUploadStrings.previewTitle), findsNothing);
    expect(members.uploads, isEmpty);
  });
}
