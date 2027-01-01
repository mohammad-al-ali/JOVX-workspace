import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/admin_utils.dart';
import '../../../widgets/admin_widgets.dart';
import '../../notifications/refresh_after_push.dart';
import '../domain/support.dart';
import 'support_strings.dart';
import 'support_ticket_controller.dart';

const _strings = SupportStrings();

/// One member's conversation with customer service: read, answer, close or reopen.
class SupportTicketScreen extends ConsumerStatefulWidget {
  const SupportTicketScreen({super.key, required this.ticketId});

  final String ticketId;

  @override
  ConsumerState<SupportTicketScreen> createState() => _SupportTicketScreenState();
}

class _SupportTicketScreenState extends ConsumerState<SupportTicketScreen> with RefreshAfterPush {
  final _reply = TextEditingController();

  SupportTicketController get _controller => ref.read(supportTicketControllerProvider(widget.ticketId).notifier);

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  @override
  void refreshAfterPush() => _controller.load();

  Future<void> _send() async {
    final failure = await _controller.send(_reply.text);
    if (!mounted) return;
    if (failure == null) {
      _reply.clear();
    } else {
      showAdminSnack(context, _strings.failure(failure), error: true);
    }
  }

  Future<void> _toggleClosed() async {
    final failure = await _controller.toggleClosed();
    if (mounted && failure != null) showAdminSnack(context, _strings.failure(failure), error: true);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(supportTicketControllerProvider(widget.ticketId));
    final conversation = state.conversation;
    final ticket = conversation?.ticket;
    final closed = ticket?.isClosed ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(ticket?.subject ?? _strings.ticketTitle),
        actions: [
          if (ticket != null)
            IconButton(
              tooltip: closed ? _strings.reopen : _strings.close,
              onPressed: state.changing ? null : _toggleClosed,
              icon: Icon(closed ? Icons.lock_open : Icons.close),
            ),
        ],
      ),
      body: conversation == null
          ? Center(
              child: state.loadFailure == null
                  ? const CircularProgressIndicator()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_strings.failure(state.loadFailure!)),
                        TextButton(onPressed: _controller.load, child: Text(_strings.retry)),
                      ],
                    ),
            )
          : Column(
              children: [
                _MemberHeader(member: conversation.ticket.member),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _controller.load,
                    child: ListView(
                      padding: const EdgeInsets.all(14),
                      children: [
                        if (conversation.hasMore)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(_strings.olderMessagesHidden, textAlign: TextAlign.center),
                          ),
                        for (final message in conversation.messages) _MessageBubble(message: message),
                      ],
                    ),
                  ),
                ),
                if (closed)
                  SafeArea(
                    top: false,
                    child: Padding(padding: const EdgeInsets.all(12), child: Text(_strings.closedNotice)),
                  )
                else
                  _ReplyBar(controller: _reply, sending: state.sending, onSend: _send),
              ],
            ),
    );
  }
}

class _MemberHeader extends StatelessWidget {
  const _MemberHeader({required this.member});

  final SupportMember member;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    color: Theme.of(context).colorScheme.surfaceContainerLowest,
    child: Text(
      [_strings.owner(member), member.number, member.phone].whereType<String>().join(' · '),
      textDirection: TextDirection.ltr,
    ),
  );
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final SupportMessage message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: message.fromSupport ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: message.fromSupport ? colors.primaryContainer : colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message.body),
            const SizedBox(height: 4),
            Text(dateTimeText(message.createdAt), style: const TextStyle(fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

class _ReplyBar extends StatelessWidget {
  const _ReplyBar({required this.controller, required this.sending, required this.onSend});

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(hintText: _strings.replyHint),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            // The app theme colours every icon button's icon like this button's fill.
            style: IconButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.onPrimary),
            tooltip: _strings.send,
            onPressed: sending ? null : onSend,
            icon: sending
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send),
          ),
        ],
      ),
    ),
  );
}
