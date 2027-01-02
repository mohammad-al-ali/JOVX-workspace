import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/notifications/services/notification_push_service.dart';
import 'package:jovx_flutter_clean/features/support/data/support_repository.dart';
import 'package:jovx_flutter_clean/features/support/domain/support_models.dart';
import 'package:jovx_flutter_clean/features/support/presentation/support_screen.dart';

SupportMessage _message(String id, String sender, String body) => SupportMessage(
  id: id,
  senderType: sender,
  body: body,
  createdAt: DateTime.utc(2026, 12, 31, 9),
  readByMemberAt: null,
  readByAdminAt: null,
);

class _FakeSupport extends SupportRepository {
  final messages = [_message('m1', 'member', 'سؤال')];

  @override
  Future<SupportTicketDetails> ticket(String id) async => SupportTicketDetails(
    ticket: const SupportTicket(
      id: 't1',
      subject: 'موضوع',
      status: 'waiting_support',
      createdAt: null,
      updatedAt: null,
      lastMessageAt: null,
      closedAt: null,
    ),
    messages: [...messages],
  );
}

void main() {
  testWidgets('the answer shows in the open conversation, and a half-written reply stays', (tester) async {
    final support = _FakeSupport();
    await tester.pumpWidget(
      MaterialApp(home: SupportChatScreen(repository: support, ticketId: 't1', fallbackSubject: 'موضوع')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'أكتب الآن');
    expect(find.text('جواب'), findsNothing);

    support.messages.add(_message('m2', 'admin', 'جواب'));
    JovxNotificationPushService.instance.incomingRevision.value++;
    await tester.pumpAndSettle();

    expect(find.text('جواب'), findsOneWidget);
    expect(find.text('أكتب الآن'), findsOneWidget);
  });
}
