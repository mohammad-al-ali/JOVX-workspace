import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/support/domain/support.dart';
import 'package:jovx_admin_flutter/features/support/presentation/support_ticket_controller.dart';
import 'package:jovx_admin_flutter/features/support/presentation/support_tickets_controller.dart';
import 'package:jovx_admin_flutter/features/support/support_providers.dart';

import 'support_fakes.dart';

void main() {
  late FakeAdminSupportRepository support;
  late ProviderContainer container;

  setUp(() {
    support = FakeAdminSupportRepository(
      tickets: [
        supportSummary(id: 'old', lastMessageAt: DateTime.utc(2026, 12, 1)),
        supportSummary(id: 'new', status: SupportTicketStatus.waitingMember, lastMessageAt: DateTime.utc(2026, 12, 3)),
        supportSummary(id: 'done', status: SupportTicketStatus.closed),
      ],
      conversation: supportConversation(),
    );
    container = ProviderContainer(overrides: [adminSupportRepositoryProvider.overrideWithValue(support)]);
    addTearDown(container.dispose);
  });

  /// Lets the controllers' first load (started after build) finish.
  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<SupportTicketsState> listed(SupportListView view) async {
    final sub = container.listen(supportTicketsControllerProvider(view), (_, _) {});
    addTearDown(sub.close);
    await settle();
    return container.read(supportTicketsControllerProvider(view));
  }

  group('tickets list', () {
    test('open tickets merge both waiting states, newest activity first, without closed ones', () async {
      final state = await listed(SupportListView.open);
      expect(state.tickets.map((t) => t.id), ['new', 'old']);
      expect(state.loading, isFalse);
      expect(support.calls, containsAll(['list:WAITING_SUPPORT', 'list:WAITING_MEMBER']));
    });

    test('route keys pick the matching list', () async {
      expect(SupportListView.fromKey('closed'), SupportListView.closed);
      expect(SupportListView.fromKey('waiting_member'), SupportListView.waitingMember);
      expect(SupportListView.fromKey(''), SupportListView.open);
      final closed = await listed(SupportListView.closed);
      expect(closed.tickets.map((t) => t.id), ['done']);
    });

    test('a failed refresh keeps the tickets shown and says why', () async {
      await listed(SupportListView.waitingSupport);
      support.failNext = const SupportFailure(SupportFailureKind.network);
      await container.read(supportTicketsControllerProvider(SupportListView.waitingSupport).notifier).load();
      final state = container.read(supportTicketsControllerProvider(SupportListView.waitingSupport));
      expect(state.tickets.map((t) => t.id), ['old']);
      expect(state.failure, SupportFailureKind.network);
    });
  });

  group('conversation', () {
    Future<SupportTicketController> opened() async {
      final sub = container.listen(supportTicketControllerProvider('t1'), (_, _) {});
      addTearDown(sub.close);
      await settle();
      return container.read(supportTicketControllerProvider('t1').notifier);
    }

    test('opening reads the ticket and marks what is shown as read', () async {
      await opened();
      expect(container.read(supportTicketControllerProvider('t1')).conversation?.ticket.id, 't1');
      expect(support.calls, contains('markRead:t1:b'));
    });

    test('a conversation without member messages marks nothing', () async {
      support.conversation = supportConversation(messages: const []);
      await opened();
      expect(support.calls.where((c) => c.startsWith('markRead')), isEmpty);
    });

    test('failing to mark as read still shows the conversation', () async {
      support.failMarkRead = true;
      await opened();
      final state = container.read(supportTicketControllerProvider('t1'));
      expect(state.conversation, isNotNull);
      expect(state.loadFailure, isNull);
    });

    test('send replies and reloads; a blank text sends nothing', () async {
      final controller = await opened();
      expect(await controller.send('   '), isNull);
      expect(await controller.send('On it'), isNull);
      expect(support.calls.where((c) => c.startsWith('reply')), ['reply:t1:On it']);
      expect(
        container.read(supportTicketControllerProvider('t1')).conversation?.ticket.status,
        SupportTicketStatus.waitingMember,
      );
      expect(container.read(supportTicketControllerProvider('t1')).sending, isFalse);
    });

    test('a refused reply returns why and keeps the conversation', () async {
      final controller = await opened();
      support.failNext = const SupportFailure(SupportFailureKind.ticketClosed);
      expect(await controller.send('On it'), SupportFailureKind.ticketClosed);
      expect(container.read(supportTicketControllerProvider('t1')).conversation, isNotNull);
    });

    test('toggleClosed closes an open ticket and reopens a closed one', () async {
      final controller = await opened();
      expect(await controller.toggleClosed(), isNull);
      expect(container.read(supportTicketControllerProvider('t1')).conversation?.ticket.isClosed, isTrue);
      expect(await controller.toggleClosed(), isNull);
      expect(container.read(supportTicketControllerProvider('t1')).conversation?.ticket.isClosed, isFalse);
      expect(support.calls.where((c) => c.startsWith('close') || c.startsWith('reopen')), ['close:t1', 'reopen:t1']);
    });

    test('reopening over the member limit returns why', () async {
      support.conversation = supportConversation(status: SupportTicketStatus.closed);
      final controller = await opened();
      support.failNext = const SupportFailure(SupportFailureKind.ticketLimitReached);
      expect(await controller.toggleClosed(), SupportFailureKind.ticketLimitReached);
    });

    test('a ticket that cannot be read says why', () async {
      support.failNext = const SupportFailure(SupportFailureKind.ticketNotFound);
      await opened();
      final state = container.read(supportTicketControllerProvider('t1'));
      expect(state.conversation, isNull);
      expect(state.loadFailure, SupportFailureKind.ticketNotFound);
    });
  });
}
