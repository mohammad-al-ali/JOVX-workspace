import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/features/admin_messages/admin_messages_providers.dart';
import 'package:jovx_admin_flutter/features/admin_messages/domain/admin_messages.dart';
import 'package:jovx_admin_flutter/features/partner_file/domain/partner_file.dart';
import 'package:jovx_admin_flutter/features/partner_file/partner_file_providers.dart';
import 'package:jovx_admin_flutter/features/partner_file/presentation/partner_file_screen.dart';
import 'package:jovx_admin_flutter/features/partner_store/partner_store_providers.dart';
import 'package:jovx_admin_flutter/features/partner_store/presentation/partner_store_screen.dart';
import 'package:jovx_admin_flutter/features/partners_list/domain/partners_list.dart';

import '../../support/fake_partner_file.dart';
import '../../support/fake_partner_store.dart';

Future<void> _open(
  WidgetTester tester,
  FakePartnerFile repository, {
  PartnerPageBuilder? walletPage,
  AdminMessagesRepository? messages,
}) async {
  tester.view.physicalSize = const Size(900, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        partnerFileRepositoryProvider.overrideWithValue(repository),
        partnerStoreRepositoryProvider.overrideWithValue(FakePartnerStore()),
        adminMessagesRepositoryProvider.overrideWithValue(messages ?? _Messages()),
      ],
      child: MaterialApp(
        theme: buildAdminTheme(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerFileScreen(
            partnerId: 'p1',
            partnerName: 'محمصة الحارة',
            today: DateTime(2026, 12, 25),
            walletPage: walletPage,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _within(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

void main() {
  testWidgets('shows who the partner is, its terms and its stores', (tester) async {
    final repo = FakePartnerFile()
      ..tier = 'GOLD'
      ..tierExpiresOn = DateTime(2026, 12, 30);
    await _open(tester, repo);
    expect(find.text('محمصة الحارة'), findsWidgets);
    expect(find.text('خالد'), findsWidgets);
    expect(find.text('0944123456'), findsOneWidget);
    expect(_within('partner-file-discount', '15%'), findsOneWidget);
    expect(find.text('ذهبي · تنتهي بعد 5 أيام'), findsOneWidget);
    expect(find.text('دمشق، المزة'), findsOneWidget);
    expect(find.text('بلا موقع على الخريطة'), findsOneWidget);
    expect(find.byKey(const Key('partner-state-banner')), findsNothing);
    // No wallet page was given: the file offers no wallet line.
    expect(find.byKey(const Key('partner-open-wallet')), findsNothing);
  });

  testWidgets('a file that cannot be read offers a retry', (tester) async {
    final repo = FakePartnerFile()..loadFails = PartnerFileFailure.network;
    await _open(tester, repo);
    expect(find.text('تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.'), findsOneWidget);
    repo.loadFails = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('الحساب'), findsOneWidget);
  });

  testWidgets('a waiting partner is activated from its banner', (tester) async {
    final repo = FakePartnerFile(status: PartnerStatus.pending);
    await _open(tester, repo);
    expect(find.text('هذا الشريك بانتظار التفعيل.'), findsOneWidget);
    await tester.tap(find.text('تفعيل الشريك'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('activate'));
    expect(find.text('تم تفعيل الشريك.'), findsOneWidget);
    expect(find.byKey(const Key('partner-state-banner')), findsNothing);
  });

  testWidgets('suspending asks for the reason and refuses an empty one', (tester) async {
    final repo = FakePartnerFile();
    await _open(tester, repo);
    await tester.tap(find.byKey(const Key('partner-suspend')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'إيقاف الشريك'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب السبب.'), findsOneWidget);
    expect(repo.calls.any((c) => c.startsWith('suspend')), isFalse);
    await tester.enterText(find.byKey(const Key('partner-reason-field')), 'مخالفة الشروط');
    await tester.tap(find.widgetWithText(FilledButton, 'إيقاف الشريك'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('suspend:مخالفة الشروط'));
    expect(find.text('هذا الشريك موقوف ولا يظهر للأعضاء.'), findsOneWidget);
    expect(find.text('السبب: مخالفة الشروط'), findsOneWidget);
    // A stopped partner is no longer offered the stop, only its lifting.
    expect(find.byKey(const Key('partner-suspend')), findsNothing);
  });

  testWidgets('a suspension is lifted after a confirmation', (tester) async {
    final repo = FakePartnerFile(status: PartnerStatus.suspended)..statusReason = 'مخالفة';
    await _open(tester, repo);
    await tester.tap(find.widgetWithText(FilledButton, 'رفع الإيقاف'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'رفع الإيقاف').last);
    await tester.pumpAndSettle();
    expect(repo.calls, contains('reactivate'));
    expect(find.byKey(const Key('partner-state-banner')), findsNothing);
  });

  testWidgets('the discount is edited in place, Arabic digits included', (tester) async {
    final repo = FakePartnerFile();
    await _open(tester, repo);
    await tester.tap(find.byKey(const Key('partner-edit-discount')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('partner-discount-field')), '١٢٠');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('الخصم يجب أن يكون بين 0 و100%.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('partner-discount-field')), '١٢٫٥');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('discount:12.5'));
    expect(_within('partner-file-discount', '12.5%'), findsOneWidget);
  });

  testWidgets('a PIN reset is confirmed, then shows the new PIN once', (tester) async {
    final repo = FakePartnerFile();
    await _open(tester, repo);
    await tester.tap(find.byKey(const Key('partner-reset-pin')));
    await tester.pumpAndSettle();
    expect(repo.calls, isNot(contains('pin')));
    await tester.tap(find.text('إنشاء رمز سري جديد'));
    await tester.pumpAndSettle();
    expect(repo.lastPin, matches(RegExp(r'^\d{6}$')));
    expect(find.text(repo.lastPin!), findsOneWidget);
    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();
    expect(find.text(repo.lastPin!), findsNothing);
  });

  testWidgets('a refused action is said in Arabic and nothing changes', (tester) async {
    final repo = FakePartnerFile()..actionFails = PartnerFileFailure.forbidden;
    await _open(tester, repo);
    await tester.tap(find.byKey(const Key('partner-terminate')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('partner-reason-field')), 'انتهى العقد');
    await tester.tap(find.widgetWithText(FilledButton, 'إنهاء الشراكة'));
    await tester.pumpAndSettle();
    expect(find.text('ليست لديك صلاحية هذا الإجراء.'), findsOneWidget);
    expect(find.byKey(const Key('partner-state-banner')), findsNothing);
  });

  testWidgets('an ended partnership offers no further action', (tester) async {
    final repo = FakePartnerFile(status: PartnerStatus.terminated)..statusReason = 'انتهى العقد';
    await _open(tester, repo);
    expect(find.text('انتهت الشراكة مع هذا الشريك نهائيًا.'), findsOneWidget);
    expect(find.text('إجراءات الحساب'), findsNothing);
    expect(find.byKey(const Key('partner-edit-discount')), findsNothing);
  });

  testWidgets('employees are read when asked for; administration stops and lifts', (tester) async {
    final repo = FakePartnerFile();
    await _open(tester, repo);
    expect(repo.calls, isNot(contains('employees')));
    await tester.tap(find.byKey(const Key('partner-show-employees')));
    await tester.pumpAndSettle();
    expect(find.text('سامر'), findsOneWidget);
    await tester.tap(find.text('إيقاف الحساب'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('partner-reason-field')), 'شكوى');
    await tester.tap(find.widgetWithText(FilledButton, 'إيقاف الحساب'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('employee:e1:stop:شكوى'));
    expect(find.text('أوقفته الإدارة'), findsOneWidget);
    await tester.tap(find.text('رفع الإيقاف'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('employee:e1:lift'));
    expect(find.text('فعّال'), findsOneWidget);
  });

  testWidgets('the store line opens the store\'s management page', (tester) async {
    await _open(tester, FakePartnerFile());
    expect(find.text('المتجر'), findsOneWidget);
    await tester.tap(find.byKey(const Key('partner-manage-store-s1')));
    await tester.pumpAndSettle();
    expect(find.byType(PartnerStoreScreen), findsOneWidget);
    expect(find.text('بيانات المتجر'), findsOneWidget);
  });

  testWidgets('a message goes to this partner only, after its title and text', (tester) async {
    final messages = _Messages();
    await _open(tester, FakePartnerFile(), messages: messages);
    await tester.tap(find.byKey(const Key('partner-send-message')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إرسال'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب العنوان والنص.'), findsOneWidget);
    expect(messages.sent, isEmpty);
    await tester.enterText(find.byKey(const Key('partner-message-title')), 'تنبيه');
    await tester.enterText(find.byKey(const Key('partner-message-body')), 'راجع رصيد المحفظة.');
    await tester.tap(find.text('إرسال'));
    await tester.pumpAndSettle();
    expect(messages.sent, ['PARTNERS|p1|تنبيه|راجع رصيد المحفظة.']);
    expect(find.text('تم إرسال الرسالة للشريك.'), findsOneWidget);
  });

  testWidgets('a partner that is not active is not offered a message', (tester) async {
    await _open(tester, FakePartnerFile(status: PartnerStatus.suspended));
    expect(find.byKey(const Key('partner-send-message')), findsNothing);
  });

  testWidgets('the wallet line opens the page it was given', (tester) async {
    await _open(
      tester,
      FakePartnerFile(),
      walletPage: (id, name) => Scaffold(body: Text('wallet of $id / $name')),
    );
    await tester.tap(find.byKey(const Key('partner-open-wallet')));
    await tester.pumpAndSettle();
    expect(find.text('wallet of p1 / محمصة الحارة'), findsOneWidget);
  });
}

class _Messages implements AdminMessagesRepository {
  final sent = <String>[];

  @override
  Future<int> send({
    required MessageAudience audience,
    required String title,
    required String body,
    String? partnerId,
  }) async {
    sent.add('${audience.wire}|$partnerId|$title|$body');
    return 1;
  }

  @override
  Future<int> audienceSize(MessageAudience audience) async => 0;

  @override
  Future<List<SentMessage>> history() async => const [];
}
