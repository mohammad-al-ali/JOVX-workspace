import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/support.dart';
import '../support_providers.dart';

/// Which tickets a list shows.
enum SupportListView {
  open({SupportTicketStatus.waitingSupport, SupportTicketStatus.waitingMember}),
  waitingSupport({SupportTicketStatus.waitingSupport}),
  waitingMember({SupportTicketStatus.waitingMember}),
  closed({SupportTicketStatus.closed});

  const SupportListView(this.statuses);
  final Set<SupportTicketStatus> statuses;

  /// From a route's status key ('', 'waiting_support', 'waiting_member', 'closed').
  static SupportListView fromKey(String key) => switch (SupportTicketStatus.fromKey(key)) {
    SupportTicketStatus.waitingSupport => waitingSupport,
    SupportTicketStatus.waitingMember => waitingMember,
    SupportTicketStatus.closed => closed,
    null => open,
  };
}

final class SupportTicketsState {
  const SupportTicketsState({this.tickets = const [], this.loading = true, this.failure});

  final List<SupportTicketSummary> tickets;
  final bool loading;

  /// Why the last fetch failed. Tickets already shown stay on screen.
  final SupportFailureKind? failure;
}

final supportTicketsControllerProvider = NotifierProvider.autoDispose
    .family<SupportTicketsController, SupportTicketsState, SupportListView>(SupportTicketsController.new);

class SupportTicketsController extends Notifier<SupportTicketsState> {
  SupportTicketsController(this.view);

  final SupportListView view;

  /// Only the newest fetch may change the list.
  int _generation = 0;

  @override
  SupportTicketsState build() {
    Future.microtask(() {
      if (ref.mounted) load();
    });
    return const SupportTicketsState();
  }

  Future<void> load() async {
    final generation = ++_generation;
    final repository = ref.read(adminSupportRepositoryProvider);
    state = SupportTicketsState(tickets: state.tickets);
    try {
      final pages = await Future.wait([for (final status in view.statuses) repository.listTickets(status: status)]);
      if (!ref.mounted || generation != _generation) return;
      final tickets = [for (final page in pages) ...page]..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
      state = SupportTicketsState(tickets: tickets, loading: false);
    } on SupportFailure catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      state = SupportTicketsState(tickets: state.tickets, loading: false, failure: failure.kind);
    }
  }
}
