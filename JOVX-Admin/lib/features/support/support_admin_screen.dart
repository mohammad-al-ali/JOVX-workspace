import 'package:flutter/material.dart';

import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/admin_weekly_records.dart';

class SupportAdminScreen extends StatefulWidget {
  final AdminRepository repository;
  final String initialStatus;

  const SupportAdminScreen({
    super.key,
    required this.repository,
    this.initialStatus = '',
  });

  @override
  State<SupportAdminScreen> createState() =>
      _SupportAdminScreenState();
}

class _SupportAdminScreenState extends State<SupportAdminScreen> {
  List<Map<String, dynamic>> rows = const [];
  bool loading = true;
  late String filter;
  String error = '';

  @override
  void initState() {
    super.initState();
    filter = _normalizedStatus(widget.initialStatus);
    load();
  }

  @override
  void didUpdateWidget(covariant SupportAdminScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStatus == widget.initialStatus) return;
    filter = _normalizedStatus(widget.initialStatus);
    load();
  }

  static String _normalizedStatus(String value) {
    final normalized = value.trim().toLowerCase();
    return const {'', 'waiting_support', 'waiting_member', 'closed'}
            .contains(normalized)
        ? normalized
        : '';
  }

  Future<void> load() async {
    loading = true;
    if (mounted) setState(() {});
    try {
      final data = await widget.repository.support(status: filter);
      rows = mapList(data['rows']).where((r) => widget.initialStatus == 'closed' ? r['status'] == 'closed' : r['status'] != 'closed').toList();
      error = '';
    } on AdminApiException catch (e) {
      error = adminErrorText(e);
    } finally {
      loading = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('خدمة العملاء'),
        actions: [
          PopupMenuButton<String>(
            initialValue: filter,
            onSelected: (value) {
              setState(() => filter = value);
              load();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: '', child: Text('الكل')),
              PopupMenuItem(
                value: 'waiting_support',
                child: Text('بانتظار الدعم'),
              ),
              PopupMenuItem(
                value: 'waiting_member',
                child: Text('بانتظار العضو'),
              ),
            ],
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: load,
              child: rows.isEmpty
                  ? ListView(
                      children: [
                        EmptyState(
                          error.isEmpty
                              ? 'لا توجد رسائل دعم'
                              : error,
                        ),
                      ],
                    )
                  : AdminWeeklyList(grouped: widget.initialStatus == 'closed', 
                            rows: rows, storageKey: 'support',
                            dateFields: const ['last_message_at', 'created_at'],
                            needsAction: (row) => row['status'] != 'closed',

                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),

                      itemBuilder: (context, index) {
                        final row = rows[index];
                        final member = mapOf(row['member']);
                        final unread = i(row['unread_count']);
                        return Card(
                          margin: const EdgeInsets.only(bottom: 9),
                          child: ListTile(
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SupportTicketScreen(
                                    repository: widget.repository,
                                    ticketId: s(row['id']),
                                  ),
                                ),
                              );
                              await load();
                            },
                            leading: CircleAvatar(
                              child: unread > 0
                                  ? Text('$unread')
                                  : const Icon(Icons.support_agent),
                            ),
                            title: Text(
                              s(row['subject']),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            subtitle: Text(
                              '${s(member['full_name'], 'عضو')} · '
                              '${s(member['member_number'])}\n'
                              '${dateTimeText(row['last_message_at'])}',
                            ),
                            isThreeLine: true,
                            trailing: AdminStatusChip(s(row['status'])),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}

class SupportTicketScreen extends StatefulWidget {
  final AdminRepository repository;
  final String ticketId;

  const SupportTicketScreen({
    super.key,
    required this.repository,
    required this.ticketId,
  });

  @override
  State<SupportTicketScreen> createState() =>
      _SupportTicketScreenState();
}

class _SupportTicketScreenState extends State<SupportTicketScreen> {
  final reply = TextEditingController();
  Map<String, dynamic>? data;
  bool sending = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    reply.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      data = await widget.repository.supportTicket(widget.ticketId);
      error = '';
    } on AdminApiException catch (e) {
      error = adminErrorText(e);
    }
    if (mounted) setState(() {});
  }

  Future<void> send() async {
    if (reply.text.trim().isEmpty || sending) return;
    setState(() => sending = true);
    try {
      await widget.repository.supportAction(
        'reply',
        widget.ticketId,
        body: reply.text,
      );
      reply.clear();
      await load();
    } on AdminApiException catch (e) {
      if (mounted) {
        showAdminSnack(context, adminErrorText(e), error: true);
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> change(String action) async {
    try {
      await widget.repository.supportAction(action, widget.ticketId);
      await load();
    } on AdminApiException catch (e) {
      if (mounted) {
        showAdminSnack(context, adminErrorText(e), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = data;
    final ticket = mapOf(current?['ticket']);
    final member = mapOf(ticket['member']);
    final messages = mapList(current?['messages']);
    final closed = s(ticket['status']) == 'closed';

    return Scaffold(
      appBar: AppBar(
        title: Text(s(ticket['subject'], 'تذكرة دعم')),
        actions: [
          if (current != null)
            IconButton(
              tooltip: closed ? 'إعادة فتح' : 'إغلاق',
              onPressed: () => change(closed ? 'reopen' : 'close'),
              icon: Icon(closed ? Icons.lock_open : Icons.close),
            ),
        ],
      ),
      body: current == null
          ? Center(
              child: error.isEmpty
                  ? const CircularProgressIndicator()
                  : Text(error),
            )
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerLowest,
                  child: Text(
                    '${s(member['full_name'])} · '
                    '${s(member['member_number'])} · '
                    '${s(member['phone'])}',
                    textDirection: TextDirection.ltr,
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: load,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        final fromAdmin =
                            s(message['sender_type']) == 'admin';
                        return Align(
                          alignment: fromAdmin
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            constraints: const BoxConstraints(maxWidth: 320),
                            decoration: BoxDecoration(
                              color: fromAdmin
                                  ? Theme.of(context)
                                      .colorScheme
                                      .primaryContainer
                                  : Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s(message['body'])),
                                const SizedBox(height: 4),
                                Text(
                                  dateTimeText(message['created_at']),
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                if (!closed)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: reply,
                              minLines: 1,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'اكتب الرد...',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed: sending ? null : send,
                            icon: sending
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.send),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
