import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/support.dart';
import '../support_providers.dart';

final class SupportTicketState {
  const SupportTicketState({this.conversation, this.loadFailure, this.sending = false, this.changing = false});

  final SupportConversation? conversation;

  /// Why the last fetch failed. A conversation already shown stays on screen.
  final SupportFailureKind? loadFailure;

  /// A reply is on its way to the server.
  final bool sending;

  /// A close or reopen is on its way to the server.
  final bool changing;

  SupportTicketState _copy({
    SupportConversation? conversation,
    SupportFailureKind? loadFailure,
    bool clearFailure = false,
    bool? sending,
    bool? changing,
  }) => SupportTicketState(
    conversation: conversation ?? this.conversation,
    loadFailure: clearFailure ? null : loadFailure ?? this.loadFailure,
    sending: sending ?? this.sending,
    changing: changing ?? this.changing,
  );
}

/// One controller per open conversation, keyed by the ticket id.
final supportTicketControllerProvider = NotifierProvider.autoDispose
    .family<SupportTicketController, SupportTicketState, String>(SupportTicketController.new);

class SupportTicketController extends Notifier<SupportTicketState> {
  SupportTicketController(this.ticketId);

  final String ticketId;
  int _generation = 0;

  AdminSupportRepository get _repository => ref.read(adminSupportRepositoryProvider);

  @override
  SupportTicketState build() {
    Future.microtask(() {
      if (ref.mounted) load();
    });
    return const SupportTicketState();
  }

  Future<void> load() async {
    final generation = ++_generation;
    try {
      final conversation = await _repository.readTicket(ticketId);
      if (!ref.mounted || generation != _generation) return;
      state = state._copy(conversation: conversation, clearFailure: true);
      await _markShownAsRead(conversation);
    } on SupportFailure catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      state = state._copy(loadFailure: failure.kind);
    }
  }

  /// Sends [body]; null when it was sent, otherwise why not (the text stays for another try).
  Future<SupportFailureKind?> send(String body) async {
    if (body.trim().isEmpty || state.sending) return null;
    state = state._copy(sending: true);
    try {
      await _repository.reply(ticketId, body);
      await load();
      return null;
    } on SupportFailure catch (failure) {
      return failure.kind;
    } finally {
      if (ref.mounted) state = state._copy(sending: false);
    }
  }

  /// Closes an open ticket or reopens a closed one; null when done, otherwise why not.
  Future<SupportFailureKind?> toggleClosed() async {
    final ticket = state.conversation?.ticket;
    if (ticket == null || state.changing) return null;
    state = state._copy(changing: true);
    try {
      if (ticket.isClosed) {
        await _repository.reopen(ticketId);
      } else {
        await _repository.close(ticketId);
      }
      await load();
      return null;
    } on SupportFailure catch (failure) {
      return failure.kind;
    } finally {
      if (ref.mounted) state = state._copy(changing: false);
    }
  }

  /// The member's messages on screen count as seen by support; later ones stay unread.
  Future<void> _markShownAsRead(SupportConversation conversation) async {
    final fromMember = conversation.messages.where((m) => !m.fromSupport);
    if (fromMember.isEmpty) return;
    try {
      await _repository.markRead(ticketId, upToMessageId: conversation.messages.last.id);
    } on SupportFailure {
      // The unread count is a hint; failing to clear it must not hide the conversation.
    }
  }
}
