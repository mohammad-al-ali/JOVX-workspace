import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/admin_utils.dart';
import '../../../widgets/admin_widgets.dart';
import '../../../widgets/admin_weekly_records.dart';
import '../../notifications/refresh_after_push.dart';
import '../domain/support.dart';
import 'support_strings.dart';
import 'support_ticket_rows.dart';
import 'support_ticket_screen.dart';
import 'support_tickets_controller.dart';

const _strings = SupportStrings();

/// Customer-service tickets. [initialStatus] is a route key: '' (open), 'waiting_support',
/// 'waiting_member' or 'closed' (weekly records).
class SupportAdminScreen extends ConsumerStatefulWidget {
  const SupportAdminScreen({super.key, this.initialStatus = ''});

  final String initialStatus;

  @override
  ConsumerState<SupportAdminScreen> createState() => _SupportAdminScreenState();
}

class _SupportAdminScreenState extends ConsumerState<SupportAdminScreen> with RefreshAfterPush {
  late SupportListView view = SupportListView.fromKey(widget.initialStatus);

  bool get _records => view == SupportListView.closed;

  @override
  void didUpdateWidget(covariant SupportAdminScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStatus != widget.initialStatus) {
      setState(() => view = SupportListView.fromKey(widget.initialStatus));
    }
  }

  @override
  void refreshAfterPush() => _reload();

  Future<void> _reload() => ref.read(supportTicketsControllerProvider(view).notifier).load();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(supportTicketsControllerProvider(view));
    final tickets = state.tickets;
    return Scaffold(
      appBar: AppBar(
        title: Text(_strings.title),
        actions: [
          if (!_records)
            PopupMenuButton<SupportListView>(
              initialValue: view,
              onSelected: (value) => setState(() => view = value),
              itemBuilder: (_) => [
                PopupMenuItem(value: SupportListView.open, child: Text(_strings.filterAll)),
                PopupMenuItem(
                  value: SupportListView.waitingSupport,
                  child: Text(_strings.status(SupportTicketStatus.waitingSupport)),
                ),
                PopupMenuItem(
                  value: SupportListView.waitingMember,
                  child: Text(_strings.status(SupportTicketStatus.waitingMember)),
                ),
              ],
            ),
        ],
      ),
      body: state.loading && tickets.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: tickets.isEmpty
                  ? ListView(
                      children: [
                        EmptyState(state.failure == null ? _strings.empty : _strings.failure(state.failure!)),
                        if (state.failure != null)
                          Center(
                            child: TextButton(onPressed: _reload, child: Text(_strings.retry)),
                          ),
                      ],
                    )
                  : AdminWeeklyList(
                      grouped: _records,
                      rows: [for (final ticket in tickets) supportTicketRow(ticket)],
                      storageKey: 'support',
                      dateFields: const ['last_message_at', 'created_at'],
                      needsAction: (row) => row['status'] != SupportTicketStatus.closed.key,
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                      itemBuilder: (context, index) => SupportTicketTile(ticket: tickets[index], onReturn: _reload),
                    ),
            ),
    );
  }
}

/// One ticket in a list; opens the conversation and calls [onReturn] when it is closed.
class SupportTicketTile extends StatelessWidget {
  const SupportTicketTile({super.key, required this.ticket, required this.onReturn});

  final SupportTicketSummary ticket;
  final Future<void> Function() onReturn;

  @override
  Widget build(BuildContext context) {
    final member = ticket.member;
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        onTap: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => SupportTicketScreen(ticketId: ticket.id)));
          await onReturn();
        },
        leading: CircleAvatar(
          child: ticket.unreadCount > 0 ? Text('${ticket.unreadCount}') : const Icon(Icons.support_agent),
        ),
        title: Text(ticket.subject, style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text([_strings.owner(member), ?member.number].join(' · ')),
            Text(dateTimeText(ticket.lastMessageAt)),
            const SizedBox(height: 6),
            AdminStatusChip(ticket.status.key, label: _strings.status(ticket.status)),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
