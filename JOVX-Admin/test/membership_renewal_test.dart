import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/core/state/admin_overview_controller.dart';
import 'package:jovx_admin_flutter/features/members/member_management_hub.dart';
import 'package:jovx_admin_flutter/features/members/renewal_review_screen.dart';
import 'package:jovx_admin_flutter/features/members/member_management_v2_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jovx_admin_flutter/features/renewal_requests/domain/renewal_request.dart';
import 'package:jovx_admin_flutter/features/renewal_requests/presentation/renewal_request_providers.dart';
import 'support/fake_renewal_requests.dart';

class FakeRenewalAdmin extends Fake implements AdminRepository {
  @override
  Future<Map<String,dynamic>> searchMembers({String query = '', String status = 'all', int offset = 0}) async => {'rows': []};
  @override
  Future<Map<String,dynamic>> membershipApplications({String status = 'pending'}) async => {'rows': []};
}

FakeRenewalRequests requestsFixture() => FakeRenewalRequests(pending: [renewalRow()])
  ..approved = [renewalRow(id: 'history', status: RenewalRequestStatus.approved, memberName: 'History Member',
      reviewNote: 'إيصال 7', paymentMethod: RenewalPaymentMethod.transfer)]
  ..rejected = [renewalRow(id: 'gone', status: RenewalRequestStatus.rejected, memberName: 'History Member', reviewNote: 'Reason')];

void main() {
  setUpAll(() async {
    final font = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (await font.exists()) {
      final loader = FontLoader('JovxQaArabic')..addFont(Future.value(ByteData.sublistView(await font.readAsBytes())));
      await loader.load();
    }
  });
  test('renewal count is separate and its route requires membership review permission', () {
    MemberManagementV2Model model(dynamic count) => MemberManagementV2Model.fromOverview(
      snapshot: {'stats': <String,dynamic>{}, 'operation_counts': {'membership_pending': 0, 'membership_renewal_pending': count}},
      capabilities: AdminCapabilities.forRole('admin'), refreshing: false, error: '',
    );
    final pending = model(2);
    expect(pending.pendingApplications, 0);
    expect(pending.pendingRenewals, 2);
    expect(pending.totalPendingRequests, 2);
    expect(pending.primaryItem?.destination, AdminDestinationId.membershipRenewals);
    expect(model(null).items.firstWhere((x) => x.destination == AdminDestinationId.membershipRenewals).count, isNull);
    expect(AdminDestinationRegistry.canOpen(AdminDestinationId.membershipRenewals, AdminCapabilities.forRole('support')), isFalse);
    expect(AdminRouteIntent.fromPayload({'destination_id': 'membership_renewals'}).destination, AdminDestinationId.membershipRenewals);
  });
  testWidgets('renewal request is visible on Members hub and opens directly', (tester) async {
    tester.view.physicalSize = const Size(430, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final overview = AdminOverviewController(repository: FakeRenewalAdmin(), initial: {
      'stats': {'members': 57, 'active_members': 7},
      'operation_counts': {'membership_pending': 0, 'membership_renewal_pending': 1},
    });
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(ProviderScope(overrides: [renewalRequestRepositoryProvider.overrideWithValue(requestsFixture())],
      child: MaterialApp(
      theme: ThemeData(fontFamily: 'JovxQaArabic', colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F3D32))),
      builder: (context, child) => RepaintBoundary(key: boundaryKey, child: child!),
      home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: MemberManagementHub(
        overview: overview, capabilities: AdminCapabilities.forRole('admin'),
        onOpenDestination: (_) async {},
      ))),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('طلبات العضوية'));
    await tester.pumpAndSettle();
    expect(find.text('طلبات التجديد'), findsOneWidget);
    await tester.ensureVisible(find.text('طلبات التجديد'));
    await tester.tap(find.text('طلبات التجديد'));
    await tester.pumpAndSettle();
    expect(find.text('عضو اختبار'), findsOneWidget);
    await tester.runAsync(() async {
      final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final picture = await boundary.toImage(pixelRatio: 1);
      final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/qa/admin-renewal-hub.png'); await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List()); picture.dispose();
    });
    await tester.pumpWidget(const SizedBox()); overview.dispose();
  });
  test('expired active rows are excluded from active filter and included in expired', () {
    final row = {'status': 'active', 'expires_at': '2000-01-01T00:00:00Z'};
    expect(filterMemberRows([row], MemberListFilter.active), isEmpty);
    expect(filterMemberRows([row], MemberListFilter.expired), hasLength(1));
    expect(effectiveMemberStatus({'status': 'suspended', 'expires_at': '2000-01-01T00:00:00Z'}), 'suspended');
  });
  testWidgets('admin cannot approve renewal until collection is confirmed', (tester) async {
    tester.view.physicalSize = const Size(430, 940); tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio);
    final boundary = GlobalKey();
    final repo = requestsFixture();
    await tester.pumpWidget(MaterialApp(theme: ThemeData(fontFamily: 'JovxQaArabic', colorSchemeSeed: const Color(0xFF0F3D32)),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: RepaintBoundary(key: boundary, child: child!)),
      home: RenewalReviewScreen(requests: repo, memberNumber: 'JVX-123456')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تحصيل وتجديد'));await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, 'تأكيد التحصيل والتجديد');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(repo.approvals, isEmpty);
    expect(find.textContaining('الانتهاء المتوقع عند الاعتماد:'), findsOneWidget);
    await tester.tap(find.byType(CheckboxListTile));await tester.pumpAndSettle();
    // Collected, but how is still unknown.
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.tap(find.byKey(const Key('renewal-method-transfer')));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  إيصال 7  ');await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    await tester.runAsync(() async {
      final image = await (boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory('build/qa').create(recursive: true);
      await File('build/qa/admin-membership-renewal.png').writeAsBytes(png!.buffer.asUint8List());
      image.dispose();
    });
    await tester.tap(button);await tester.pumpAndSettle();
    expect(repo.approvals, [('fixture-request', RenewalPaymentMethod.transfer, 'إيصال 7')]);
    expect(repo.lastMemberNumber, 'JVX-123456');
    expect(find.text('تم اعتماد التجديد.'), findsOneWidget);
    expect(find.text('لا توجد طلبات تجديد في هذه الحالة.'), findsOneWidget);
    await tester.tap(find.text('معتمدة')); await tester.pumpAndSettle();
    expect(find.text('History Member'), findsOneWidget);
    expect(find.text('التحصيل: تحويل · إيصال 7'), findsOneWidget);
    expect(find.text('تحصيل وتجديد'), findsNothing);
    await tester.tap(find.text('مرفوضة')); await tester.pumpAndSettle();
    expect(find.text('سبب الرفض: Reason'), findsOneWidget);
    expect(find.text('رفض'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('a reject needs a reason and a closed request shows the server error', (tester) async {
    final repo = requestsFixture();
    await tester.pumpWidget(MaterialApp(home: Directionality(textDirection: TextDirection.rtl,
      child: RenewalReviewScreen(requests: repo))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('رفض'));await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, 'رفض الطلب');
    await tester.enterText(find.byType(TextField), 'لا');await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    repo.failWith = 'RENEWAL_REQUEST_CLOSED';
    await tester.enterText(find.byType(TextField), 'لم يتم الدفع');await tester.pumpAndSettle();
    await tester.tap(button);await tester.pumpAndSettle();
    expect(repo.rejections, isEmpty);
    expect(find.text('تمت مراجعة هذا الطلب مسبقًا. حدّث القائمة.'), findsOneWidget);
    expect(find.text('عضو اختبار'), findsOneWidget);
  });
}
