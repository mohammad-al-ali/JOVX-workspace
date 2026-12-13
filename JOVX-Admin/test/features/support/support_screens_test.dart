import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/features/support/domain/support.dart';
import 'package:jovx_admin_flutter/features/support/presentation/support_admin_screen.dart';
import 'package:jovx_admin_flutter/features/support/support_providers.dart';

import 'support_fakes.dart';

Future<void> _show(WidgetTester tester, FakeAdminSupportRepository support, Widget screen) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [adminSupportRepositoryProvider.overrideWithValue(support)],
      child: MaterialApp(
        theme: buildAdminTheme(),
        home: Directionality(textDirection: TextDirection.rtl, child: screen),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a staff member opens a ticket, answers it and closes it', (tester) async {
    final support = FakeAdminSupportRepository(
      tickets: [supportSummary(unread: 2)],
      conversation: supportConversation(),
    );
    await _show(tester, support, const SupportAdminScreen());

    expect(find.text('Card not working'), findsOneWidget);
    expect(find.text('2'), findsOneWidget, reason: 'the unread count is shown');
    expect(find.text('بانتظار الدعم'), findsOneWidget);

    await tester.tap(find.text('Card not working'));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('Hi Sara'), findsOneWidget);
    expect(support.calls, contains('markRead:t1:b'));

    await tester.enterText(find.byType(TextField), 'We fixed it');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(support.calls, contains('reply:t1:We fixed it'));

    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    expect(support.calls, contains('close:t1'));
    expect(find.byType(TextField), findsNothing, reason: 'a closed ticket cannot be answered');
    expect(find.byTooltip('إعادة فتح'), findsOneWidget);
  });

  testWidgets('a refused reopen shows why', (tester) async {
    final support = FakeAdminSupportRepository(
      tickets: [supportSummary(status: SupportTicketStatus.closed)],
      conversation: supportConversation(status: SupportTicketStatus.closed),
    );
    await _show(tester, support, const SupportAdminScreen(initialStatus: 'closed'));
    expect(support.calls.first, 'list:CLOSED');

    await tester.tap(find.text('Card not working'));
    await tester.pumpAndSettle();
    support.failNext = const SupportFailure(SupportFailureKind.ticketLimitReached);
    await tester.tap(find.byTooltip('إعادة فتح'));
    await tester.pumpAndSettle();
    expect(find.textContaining('3 تذاكر مفتوحة'), findsOneWidget);
  });

  testWidgets('a failed list says why and offers a retry', (tester) async {
    final support = FakeAdminSupportRepository()..failNext = const SupportFailure(SupportFailureKind.forbidden);
    await _show(tester, support, const SupportAdminScreen(initialStatus: 'waiting_member'));
    expect(find.text('لا تملك صلاحية خدمة العملاء.'), findsOneWidget);

    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد رسائل دعم'), findsOneWidget);
    expect(support.calls, ['list:WAITING_MEMBER', 'list:WAITING_MEMBER']);
  });
}
